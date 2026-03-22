#!/usr/bin/env bash
# ============================================================
#  DineFlow — Direct Payment: Open Razorpay immediately
#  after placing an order (no separate "Pay Now" step)
#  Run from inside savoria-restaurant folder:
#  bash fix_direct_payment.sh
# ============================================================

if [ -f "frontend/src/App.jsx" ]; then ROOT=".";
elif [ -f "../frontend/src/App.jsx" ]; then ROOT="..";
else echo "❌ Run from inside savoria-restaurant folder."; exit 1; fi

echo "🔄 Patching MyOrders — direct Razorpay on Place Order..."

cat > "$ROOT/frontend/src/pages/customer/MyOrders.jsx" << 'EOF'
import React, { useEffect, useState, useCallback } from 'react';
import { Plus, CreditCard, CheckCircle2, XCircle, Download, Loader2, Eye } from 'lucide-react';
import { orderApi, menuApi, tableApi, paymentApi } from '../../api';
import { Button, Modal, Alert, StatusBadge } from '../../components/ui';
import { getAxiosError, formatCurrency, formatDateTime, formatDate } from '../../utils/error';
import { useRazorpay } from '../../hooks/useRazorpay';
import toast from 'react-hot-toast';

// ── Payment state per order ────────────────────────────────────────────────────
const PAY_IDLE    = 'idle';
const PAY_LOADING = 'loading';
const PAY_SUCCESS = 'success';
const PAY_FAILED  = 'failed';

export default function MyOrdersPage() {
  // Order list
  const [orders, setOrders]       = useState([]);
  const [loading, setLoading]     = useState(true);

  // Create order modal
  const [createModal, setCreate]  = useState(false);
  const [menuItems, setMenuItems] = useState([]);
  const [tables, setTables]       = useState([]);
  const [cart, setCart]           = useState([]);
  const [tableId, setTableId]     = useState('');
  const [orderType, setOrderType] = useState('Dine-in');
  const [menuCat, setMenuCat]     = useState('');
  const [creating, setCreating]   = useState(false);
  const [err, setErr]             = useState('');

  // View order modal
  const [viewOrder, setViewOrder] = useState(null);

  // Payment state map: { [orderId]: 'idle' | 'loading' | 'success' | 'failed' }
  const [payState, setPayState]   = useState({});

  const { openCheckout } = useRazorpay();

  // ── Load orders ──────────────────────────────────────────────────────────────
  const load = useCallback(async () => {
    setLoading(true);
    try {
      const r = await orderApi.getMyOrders();
      setOrders(r.data.data.orders);
    } finally { setLoading(false); }
  }, []);

  useEffect(() => { load(); }, [load]);

  // ── Open create modal ────────────────────────────────────────────────────────
  const openCreate = async () => {
    const [m, t] = await Promise.all([
      menuApi.getAll({ available: true }),
      tableApi.getAll(),
    ]);
    setMenuItems(m.data.data.items);
    setTables(t.data.data.tables.filter(x => x.status === 'Available'));
    setCart([]); setTableId(''); setOrderType('Dine-in'); setMenuCat(''); setErr('');
    setCreate(true);
  };

  // ── Cart helpers ─────────────────────────────────────────────────────────────
  const addToCart = item => setCart(prev => {
    const ex = prev.find(c => c.menuItemId === item._id);
    return ex
      ? prev.map(c => c.menuItemId === item._id ? { ...c, quantity: c.quantity + 1 } : c)
      : [...prev, { menuItemId: item._id, name: item.name, price: item.price, quantity: 1 }];
  });

  const updateQty = (id, d) => setCart(prev =>
    prev.map(c => c.menuItemId === id ? { ...c, quantity: c.quantity + d } : c).filter(c => c.quantity > 0)
  );

  const removeFromCart = id => setCart(prev => prev.filter(c => c.menuItemId !== id));

  // ── Place order → then immediately open Razorpay ─────────────────────────────
  const placeAndPay = async () => {
    if (!cart.length) return setErr('Add at least one item.');
    setCreating(true); setErr('');

    let newOrder = null;

    try {
      // 1. Create the order
      const orderRes = await orderApi.create({
        tableId:   tableId || undefined,
        items:     cart,
        orderType,
      });
      newOrder = orderRes.data.data.order;
      toast.success('Order placed! Opening payment…');
      setCreate(false);
      await load(); // refresh list so order appears

    } catch (e) {
      setErr(getAxiosError(e));
      setCreating(false);
      return;
    }

    setCreating(false);

    if (!newOrder?._id) return;

    // 2. Immediately trigger Razorpay for the new order
    await triggerPayment(newOrder._id, newOrder.total);
  };

  // ── Razorpay flow ─────────────────────────────────────────────────────────────
  const triggerPayment = async (orderId, amount) => {
    setPayState(s => ({ ...s, [orderId]: PAY_LOADING }));

    try {
      // Create Razorpay order on backend
      const { data } = await paymentApi.createOrder(orderId);
      const { razorpayOrderId, amountPaise, keyId, prefill } = data.data;

      await openCheckout({
        razorpayOrderId,
        amountPaise,
        keyId,
        prefill,
        description: 'DineFlow Restaurant Order',

        onSuccess: async (response) => {
          try {
            setPayState(s => ({ ...s, [orderId]: PAY_LOADING }));
            await paymentApi.verify({ ...response, orderId });
            setPayState(s => ({ ...s, [orderId]: PAY_SUCCESS }));
            toast.success('🎉 Payment successful! Order confirmed.');
            load(); // refresh orders
          } catch (e) {
            setPayState(s => ({ ...s, [orderId]: PAY_FAILED }));
            toast.error(e?.response?.data?.message || 'Verification failed. Contact support.');
          }
        },

        onFailure: (err) => {
          setPayState(s => ({ ...s, [orderId]: PAY_FAILED }));
          toast.error(err.description || 'Payment failed. Please retry.');
        },

        onDismiss: () => {
          setPayState(s => ({ ...s, [orderId]: PAY_IDLE }));
          toast('Payment cancelled. You can retry from your order.', { icon: '↩' });
          load();
        },
      });
    } catch (e) {
      setPayState(s => ({ ...s, [orderId]: PAY_FAILED }));
      toast.error(e?.response?.data?.message || 'Could not initiate payment.');
    }
  };

  // ── Invoice download ──────────────────────────────────────────────────────────
  const downloadInvoice = async (orderId) => {
    try {
      const res  = await paymentApi.downloadInvoice(orderId);
      const url  = URL.createObjectURL(new Blob([res.data], { type: 'application/pdf' }));
      const link = document.createElement('a');
      link.href = url;
      link.download = `DineFlow-Invoice-${orderId}.pdf`;
      link.click();
      URL.revokeObjectURL(url);
      toast.success('Invoice downloaded!');
    } catch { toast.error('Invoice download failed.'); }
  };

  // ── Cancel order ──────────────────────────────────────────────────────────────
  const cancel = async (id) => {
    if (!confirm('Cancel this order?')) return;
    try { await orderApi.cancel(id); toast.success('Order cancelled'); load(); }
    catch (e) { toast.error(getAxiosError(e)); }
  };

  // ── Render helpers ────────────────────────────────────────────────────────────
  const cats       = [...new Set(menuItems.map(m => m.category))];
  const filteredMenu = menuCat ? menuItems.filter(m => m.category === menuCat) : menuItems;
  const cartTotal  = cart.reduce((s, i) => s + i.price * i.quantity, 0);

  const statusColor = {
    Pending:   'border-yellow-200 bg-yellow-50/30',
    Preparing: 'border-blue-200 bg-blue-50/30',
    Served:    'border-purple-200 bg-purple-50/30',
    Completed: 'border-green-200 bg-green-50/30',
    Cancelled: 'border-stone-200 bg-stone-50',
  };

  // Payment action button per order
  const PayAction = ({ order }) => {
    const ps = payState[order._id] || PAY_IDLE;

    if (order.isPaid || order.status === 'Completed') {
      return (
        <button onClick={() => downloadInvoice(order._id)}
          className="flex items-center gap-1.5 px-3 py-1.5 bg-green-50 text-green-700 border border-green-200 rounded-lg text-xs font-semibold hover:bg-green-100 transition-colors">
          <Download className="w-3.5 h-3.5"/>Invoice
        </button>
      );
    }

    if (order.status === 'Cancelled') return null;

    if (ps === PAY_SUCCESS) {
      return (
        <span className="flex items-center gap-1.5 px-3 py-1.5 bg-green-100 text-green-700 rounded-lg text-xs font-semibold">
          <CheckCircle2 className="w-3.5 h-3.5"/>Paid
        </span>
      );
    }

    if (ps === PAY_LOADING) {
      return (
        <span className="flex items-center gap-1.5 px-3 py-1.5 bg-stone-100 text-stone-500 rounded-lg text-xs font-semibold">
          <Loader2 className="w-3.5 h-3.5 animate-spin"/>Processing…
        </span>
      );
    }

    if (ps === PAY_FAILED) {
      return (
        <button onClick={() => triggerPayment(order._id, order.total)}
          className="flex items-center gap-1.5 px-3 py-1.5 bg-red-50 text-red-600 border border-red-200 rounded-lg text-xs font-semibold hover:bg-red-100 transition-colors">
          <XCircle className="w-3.5 h-3.5"/>Retry Payment
        </button>
      );
    }

    // idle — show Pay Now
    return (
      <button onClick={() => triggerPayment(order._id, order.total)}
        className="flex items-center gap-1.5 px-3 py-1.5 bg-brand-600 text-white rounded-lg text-xs font-semibold hover:bg-brand-700 active:bg-brand-800 transition-colors">
        <CreditCard className="w-3.5 h-3.5"/>Pay Now
      </button>
    );
  };

  // ── JSX ───────────────────────────────────────────────────────────────────────
  return (
    <div className="space-y-6 animate-fade-in">
      {/* Header */}
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-2xl font-display font-bold text-stone-900">My Orders</h1>
          <p className="text-stone-500 text-sm">{orders.length} orders placed</p>
        </div>
        <Button onClick={openCreate} size="sm">
          <Plus className="w-4 h-4"/>Place Order
        </Button>
      </div>

      {/* Order list */}
      {loading
        ? <div className="flex justify-center py-16"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin"/></div>
        : orders.length === 0
          ? (
            <div className="card p-16 text-center">
              <div className="text-5xl mb-4">🍽</div>
              <p className="text-stone-700 font-semibold mb-1">No orders yet</p>
              <p className="text-stone-400 text-sm mb-4">Place your first order!</p>
              <Button onClick={openCreate}>Browse Menu</Button>
            </div>
          )
          : (
            <div className="space-y-3">
              {orders.map(o => (
                <div key={o._id}
                  className={`card p-5 border transition-all ${statusColor[o.status] || 'border-stone-100'}`}>
                  <div className="flex items-start justify-between gap-3">
                    <div className="flex-1 min-w-0">
                      <div className="flex items-center gap-2 flex-wrap">
                        <p className="font-bold text-stone-900">{o.orderNumber}</p>
                        <StatusBadge status={o.status}/>
                        {o.isPaid && (
                          <span className="text-xs font-semibold px-2 py-0.5 bg-green-100 text-green-700 rounded-full">PAID</span>
                        )}
                      </div>
                      <p className="text-xs text-stone-400 mt-0.5">
                        {formatDateTime(o.createdAt)} · {o.orderType}
                        {o.table?.tableNumber ? ` · Table ${o.table.tableNumber}` : ''}
                      </p>
                      <p className="text-sm text-stone-500 mt-2 line-clamp-1">
                        {o.items?.map(i => `${i.name} ×${i.quantity}`).join(' · ')}
                      </p>
                    </div>
                    <div className="text-right flex-shrink-0">
                      <p className="font-bold text-stone-900 text-lg">{formatCurrency(o.total)}</p>
                      <p className="text-xs text-stone-400">incl. 18% GST</p>
                    </div>
                  </div>

                  {/* Actions row */}
                  <div className="flex items-center justify-between mt-4 pt-3 border-t border-stone-100/80">
                    <button onClick={() => setViewOrder(o)}
                      className="flex items-center gap-1.5 text-xs text-stone-500 hover:text-stone-800 transition-colors">
                      <Eye className="w-3.5 h-3.5"/>View details
                    </button>
                    <div className="flex items-center gap-2">
                      {o.status === 'Pending' && !o.isPaid && (
                        <button onClick={() => cancel(o._id)}
                          className="text-xs text-red-400 hover:text-red-600 transition-colors">
                          Cancel
                        </button>
                      )}
                      <PayAction order={o}/>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )
      }

      {/* ── Create order modal ─────────────────────────────────────────────────── */}
      <Modal open={createModal} onClose={() => setCreate(false)} title="Place Order"
        footer={
          <div className="flex items-center justify-between">
            <div className="text-sm">
              {cart.length > 0
                ? <span className="font-semibold text-stone-900">{formatCurrency(cartTotal * 1.18)} <span className="text-stone-400 font-normal text-xs">incl. 18% GST</span></span>
                : <span className="text-stone-400">No items added</span>
              }
            </div>
            <div className="flex gap-2">
              <Button variant="secondary" onClick={() => setCreate(false)}>Cancel</Button>
              <Button loading={creating} onClick={placeAndPay} disabled={!cart.length}>
                {cart.length > 0 ? `Place Order (${cart.length})` : 'Place Order'}
              </Button>
            </div>
          </div>
        }>
        <div className="space-y-4">
          {err && <Alert message={err}/>}

          {/* Order type + table */}
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-sm font-medium text-stone-700 mb-1.5">Order type</label>
              <select className="input-field" value={orderType} onChange={e => setOrderType(e.target.value)}>
                {['Dine-in', 'Takeaway', 'Delivery'].map(t => <option key={t}>{t}</option>)}
              </select>
            </div>
            <div>
              <label className="block text-sm font-medium text-stone-700 mb-1.5">Table (optional)</label>
              <select className="input-field" value={tableId} onChange={e => setTableId(e.target.value)}>
                <option value="">No table</option>
                {tables.map(t => <option key={t._id} value={t._id}>Table {t.tableNumber}</option>)}
              </select>
            </div>
          </div>

          {/* Category tabs */}
          <div className="flex gap-1.5 flex-wrap">
            {['', ...cats].map(c => (
              <button key={c} onClick={() => setMenuCat(c)}
                className={`px-3 py-1 rounded-xl text-xs font-medium transition-all ${menuCat === c ? 'bg-brand-600 text-white' : 'bg-stone-100 text-stone-600 hover:bg-stone-200'}`}>
                {c || 'All'}
              </button>
            ))}
          </div>

          {/* Menu list */}
          <div className="border border-stone-200 rounded-xl overflow-hidden">
            <div className="divide-y divide-stone-50 overflow-y-auto" style={{ maxHeight: '200px' }}>
              {filteredMenu.map(m => (
                <button key={m._id} onClick={() => addToCart(m)}
                  className="flex items-center justify-between w-full px-4 py-2.5 hover:bg-brand-50 active:bg-brand-100 text-left transition-colors">
                  <div className="flex items-center gap-2">
                    <span className={`w-2.5 h-2.5 rounded-sm border-2 flex-shrink-0 ${m.isVeg ? 'border-green-500' : 'border-red-500'}`}/>
                    <span className="text-sm font-medium text-stone-900">{m.name}</span>
                  </div>
                  <span className="text-sm font-bold text-brand-600 ml-4 flex-shrink-0">{formatCurrency(m.price)}</span>
                </button>
              ))}
            </div>
          </div>

          {/* Cart */}
          {cart.length > 0 && (
            <div className="border border-stone-200 rounded-xl overflow-hidden">
              <div className="divide-y divide-stone-50 overflow-y-auto" style={{ maxHeight: '180px' }}>
                {cart.map(c => (
                  <div key={c.menuItemId} className="flex items-center gap-2 px-3 py-2.5">
                    <span className="text-sm text-stone-900 flex-1 truncate">{c.name}</span>
                    <button onClick={() => updateQty(c.menuItemId, -1)}
                      className="w-7 h-7 rounded-lg bg-stone-100 hover:bg-stone-200 font-bold flex items-center justify-center text-stone-700 transition-colors">−</button>
                    <span className="w-7 text-center text-sm font-semibold text-stone-900">{c.quantity}</span>
                    <button onClick={() => updateQty(c.menuItemId, 1)}
                      className="w-7 h-7 rounded-lg bg-stone-100 hover:bg-stone-200 font-bold flex items-center justify-center text-stone-700 transition-colors">+</button>
                    <span className="text-sm font-semibold w-20 text-right text-stone-900">{formatCurrency(c.price * c.quantity)}</span>
                    <button onClick={() => removeFromCart(c.menuItemId)} className="text-red-400 hover:text-red-600 ml-1 transition-colors">✕</button>
                  </div>
                ))}
              </div>
              {/* Totals */}
              <div className="bg-stone-50 border-t border-stone-200 px-4 py-3 space-y-1">
                <div className="flex justify-between text-xs text-stone-500">
                  <span>Subtotal</span><span>{formatCurrency(cartTotal)}</span>
                </div>
                <div className="flex justify-between text-xs text-stone-500">
                  <span>GST (18%)</span><span>{formatCurrency(cartTotal * 0.18)}</span>
                </div>
                <div className="flex justify-between font-bold text-sm text-stone-900 pt-1 border-t border-stone-200">
                  <span>Total (incl. GST)</span>
                  <span className="text-brand-600">{formatCurrency(cartTotal * 1.18)}</span>
                </div>
              </div>
            </div>
          )}

          {/* Payment notice */}
          {cart.length > 0 && (
            <div className="flex items-center gap-2 bg-brand-50 border border-brand-100 rounded-xl px-4 py-3">
              <CreditCard className="w-4 h-4 text-brand-600 flex-shrink-0"/>
              <p className="text-xs text-brand-700">
                <span className="font-semibold">Razorpay payment will open immediately</span> after placing your order. Supports UPI, QR, Card & Net Banking.
              </p>
            </div>
          )}
        </div>
      </Modal>

      {/* ── View order modal ───────────────────────────────────────────────────── */}
      {viewOrder && (
        <Modal open={!!viewOrder} onClose={() => setViewOrder(null)} title={viewOrder.orderNumber}
          footer={
            <div className="flex items-center justify-between">
              {viewOrder.isPaid && (
                <button onClick={() => { downloadInvoice(viewOrder._id); setViewOrder(null); }}
                  className="flex items-center gap-1.5 px-3 py-2 bg-brand-50 text-brand-700 border border-brand-200 rounded-xl text-sm font-medium hover:bg-brand-100 transition-colors">
                  <Download className="w-4 h-4"/>Download Invoice
                </button>
              )}
              <Button variant="secondary" onClick={() => setViewOrder(null)} className="ml-auto">Close</Button>
            </div>
          }>
          <div className="space-y-4">
            <div className="flex items-center justify-between">
              <StatusBadge status={viewOrder.status}/>
              <span className="text-xs text-stone-400">{formatDateTime(viewOrder.createdAt)}</span>
            </div>

            <div className="grid grid-cols-2 gap-3 text-sm">
              <div className="bg-stone-50 rounded-xl p-3">
                <p className="text-stone-400 text-xs">Order type</p>
                <p className="font-semibold mt-0.5">{viewOrder.orderType}</p>
              </div>
              <div className="bg-stone-50 rounded-xl p-3">
                <p className="text-stone-400 text-xs">Payment</p>
                <p className={`font-semibold mt-0.5 ${viewOrder.isPaid ? 'text-green-600' : 'text-orange-500'}`}>
                  {viewOrder.isPaid ? '✓ Paid' : 'Pending'}
                </p>
              </div>
            </div>

            {/* Items */}
            <div className="border border-stone-100 rounded-xl overflow-hidden">
              <div className="divide-y divide-stone-50">
                {viewOrder.items?.map((i, idx) => (
                  <div key={idx} className="flex justify-between px-4 py-2.5 text-sm">
                    <span className="text-stone-700">{i.name} × {i.quantity}</span>
                    <span className="font-semibold">{formatCurrency(i.subtotal)}</span>
                  </div>
                ))}
              </div>
              <div className="bg-stone-50 border-t border-stone-100 px-4 py-3 space-y-1">
                <div className="flex justify-between text-xs text-stone-500"><span>Subtotal</span><span>{formatCurrency(viewOrder.subtotal)}</span></div>
                <div className="flex justify-between text-xs text-stone-500"><span>GST (18%)</span><span>{formatCurrency(viewOrder.gst)}</span></div>
                <div className="flex justify-between font-bold text-sm pt-1 border-t border-stone-100">
                  <span>Total</span><span>{formatCurrency(viewOrder.total)}</span>
                </div>
              </div>
            </div>

            {/* Pay action inside modal too */}
            {!viewOrder.isPaid && viewOrder.status !== 'Cancelled' && (
              <button onClick={() => { triggerPayment(viewOrder._id, viewOrder.total); setViewOrder(null); }}
                className="w-full flex items-center justify-center gap-2 px-4 py-3 bg-brand-600 text-white rounded-xl text-sm font-semibold hover:bg-brand-700 transition-colors">
                <CreditCard className="w-4 h-4"/>Pay {formatCurrency(viewOrder.total)} Now
              </button>
            )}
          </div>
        </Modal>
      )}
    </div>
  );
}
EOF

echo ""
echo "✅ Done! Direct payment flow active."
echo ""
echo "New flow:"
echo "  1. Click 'Place Order'"
echo "  2. Add items to cart"
echo "  3. Click 'Place Order (N)'"
echo "  4. ✅ Razorpay popup opens IMMEDIATELY"
echo "  5. Pay via UPI / QR / Card"
echo "  6. Order confirmed automatically"
echo ""
echo "Each order card also shows:"
echo "  • 💳 Pay Now  — for unpaid orders"
echo "  • 📄 Invoice  — for paid/completed orders"
echo "  • Retry       — if payment failed"
echo ""
echo "Vite hot-reloads automatically."
