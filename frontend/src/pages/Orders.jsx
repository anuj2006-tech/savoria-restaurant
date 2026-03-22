import React, { useEffect, useState } from 'react';
import { Plus, RefreshCw, Eye, X } from 'lucide-react';
import { orderApi, menuApi, tableApi } from '../api';
import { Button, Modal, Alert, StatusBadge } from '../components/ui';
import { getAxiosError, formatCurrency, formatDateTime } from '../utils/error';
import toast from 'react-hot-toast';

const STATUSES = ['Pending', 'Preparing', 'Served', 'Completed', 'Cancelled'];
const CATS = ['Starters', 'Main Course', 'Drinks', 'Desserts'];

export default function OrdersPage() {
  const [orders, setOrders] = useState([]);
  const [loading, setLoading] = useState(true);
  const [filter, setFilter] = useState('');
  const [createModal, setCreateModal] = useState(false);
  const [viewModal, setViewModal] = useState(null);
  const [menuItems, setMenuItems] = useState([]);
  const [tables, setTables] = useState([]);
  const [cart, setCart] = useState([]);
  const [tableId, setTableId] = useState('');
  const [orderType, setOrderType] = useState('Dine-in');
  const [menuCat, setMenuCat] = useState('');
  const [creating, setCreating] = useState(false);
  const [err, setErr] = useState('');

  const load = async () => {
    setLoading(true);
    try { const r = await orderApi.getAll({ status: filter, limit: 50 }); setOrders(r.data.data.orders); }
    finally { setLoading(false); }
  };
  useEffect(() => { load(); }, [filter]);

  const openCreate = async () => {
    const [m, t] = await Promise.all([menuApi.getAll({ available: true }), tableApi.getAll()]);
    setMenuItems(m.data.data.items);
    setTables(t.data.data.tables.filter(x => x.status === 'Available'));
    setCart([]); setTableId(''); setOrderType('Dine-in'); setMenuCat(''); setErr('');
    setCreateModal(true);
  };

  const addToCart = item => setCart(prev => {
    const ex = prev.find(c => c.menuItemId === item._id);
    return ex ? prev.map(c => c.menuItemId === item._id ? { ...c, quantity: c.quantity + 1 } : c)
              : [...prev, { menuItemId: item._id, name: item.name, price: item.price, quantity: 1 }];
  });
  const changeQty = (id, delta) => setCart(prev => prev.map(c => c.menuItemId === id ? { ...c, quantity: Math.max(0, c.quantity + delta) } : c).filter(c => c.quantity > 0));
  const removeItem = id => setCart(prev => prev.filter(c => c.menuItemId !== id));

  const placeOrder = async () => {
    if (!cart.length) return setErr('Please add at least one item.');
    setCreating(true); setErr('');
    try {
      await orderApi.create({ tableId: tableId || undefined, items: cart, orderType });
      toast.success('Order placed successfully!');
      setCreateModal(false); load();
    } catch (e) { setErr(getAxiosError(e)); } finally { setCreating(false); }
  };

  const updateStatus = async (id, status) => {
    try { await orderApi.updateStatus(id, status); load(); toast.success(`Updated to ${status}`); }
    catch (e) { toast.error(getAxiosError(e)); }
  };

  const cartTotal = cart.reduce((s, i) => s + i.price * i.quantity, 0);
  const filteredMenu = menuCat ? menuItems.filter(m => m.category === menuCat) : menuItems;

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div><h1 className="text-2xl font-display font-bold text-stone-900">Orders</h1><p className="text-stone-500 text-sm">{orders.length} orders</p></div>
        <div className="flex gap-2">
          <Button variant="secondary" size="sm" onClick={load}><RefreshCw className="w-4 h-4" />Refresh</Button>
          <Button size="sm" onClick={openCreate}><Plus className="w-4 h-4" />New order</Button>
        </div>
      </div>

      <div className="flex gap-2 flex-wrap">
        {['', ...STATUSES].map(s => (
          <button key={s} onClick={() => setFilter(s)} className={`px-3 py-1.5 rounded-xl text-xs font-medium transition-all ${filter === s ? 'bg-brand-600 text-white' : 'bg-stone-100 text-stone-600 hover:bg-stone-200'}`}>
            {s || 'All'}
          </button>
        ))}
      </div>

      {loading ? <div className="flex justify-center py-12"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" /></div> : (
        <div className="card overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead><tr className="bg-stone-50 border-b border-stone-100">
                {['Order #', 'Table', 'Items', 'Total', 'Status', 'Type', 'Time', 'Actions'].map(h => (
                  <th key={h} className="text-left px-4 py-3 text-xs font-semibold text-stone-500 uppercase tracking-wide whitespace-nowrap">{h}</th>
                ))}
              </tr></thead>
              <tbody className="divide-y divide-stone-50">
                {orders.length === 0
                  ? <tr><td colSpan={8} className="text-center py-12 text-stone-400">No orders found</td></tr>
                  : orders.map(o => (
                    <tr key={o._id} className="hover:bg-stone-50 transition-colors">
                      <td className="px-4 py-3 font-mono text-xs font-medium text-stone-900">{o.orderNumber}</td>
                      <td className="px-4 py-3 text-stone-600">{o.table?.tableNumber ? `T${o.table.tableNumber}` : '—'}</td>
                      <td className="px-4 py-3 text-stone-500">{o.items.length}</td>
                      <td className="px-4 py-3 font-semibold text-stone-900">{formatCurrency(o.total)}</td>
                      <td className="px-4 py-3"><StatusBadge status={o.status} /></td>
                      <td className="px-4 py-3 text-stone-500 text-xs">{o.orderType}</td>
                      <td className="px-4 py-3 text-stone-400 text-xs whitespace-nowrap">{formatDateTime(o.createdAt)}</td>
                      <td className="px-4 py-3">
                        <div className="flex items-center gap-1">
                          <button onClick={() => setViewModal(o)} className="p-1.5 hover:bg-stone-100 rounded-lg text-stone-400"><Eye className="w-3.5 h-3.5" /></button>
                          {!['Completed', 'Cancelled'].includes(o.status) && (
                            <select onChange={e => { if (e.target.value) updateStatus(o._id, e.target.value); }} defaultValue=""
                              className="text-xs border border-stone-200 rounded-lg px-2 py-1 bg-white cursor-pointer focus:outline-none">
                              <option value="" disabled>Update…</option>
                              {STATUSES.filter(s => s !== o.status).map(s => <option key={s}>{s}</option>)}
                            </select>
                          )}
                        </div>
                      </td>
                    </tr>
                  ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* ── Create Order Modal ── */}
      <Modal open={createModal} onClose={() => setCreateModal(false)} title="New Order"
        footer={
          <div className="flex items-center justify-between">
            <p className="text-sm font-semibold text-stone-700">
              {cart.length > 0 ? `${cart.length} item${cart.length > 1 ? 's' : ''} · ${formatCurrency(cartTotal * 1.18)} (incl. GST)` : 'No items added'}
            </p>
            <div className="flex gap-2">
              <Button variant="secondary" onClick={() => setCreateModal(false)}>Cancel</Button>
              <Button loading={creating} onClick={placeOrder} disabled={cart.length === 0}>Place Order</Button>
            </div>
          </div>
        }>
        <div className="space-y-4">
          {err && <Alert message={err} />}

          {/* Order type + table */}
          <div className="grid grid-cols-2 gap-3">
            <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Order type</label>
              <select className="input-field" value={orderType} onChange={e => setOrderType(e.target.value)}>
                {['Dine-in', 'Takeaway', 'Delivery'].map(t => <option key={t}>{t}</option>)}
              </select></div>
            <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Table (optional)</label>
              <select className="input-field" value={tableId} onChange={e => setTableId(e.target.value)}>
                <option value="">No table</option>
                {tables.map(t => <option key={t._id} value={t._id}>Table {t.tableNumber} ({t.capacity} seats)</option>)}
              </select></div>
          </div>

          {/* Category tabs */}
          <div>
            <p className="text-sm font-medium text-stone-700 mb-2">Select items</p>
            <div className="flex gap-2 flex-wrap mb-3">
              {['All', ...CATS].map(c => (
                <button key={c} onClick={() => setMenuCat(c === 'All' ? '' : c)}
                  className={`px-3 py-1 rounded-lg text-xs font-medium transition-all ${(c === 'All' ? !menuCat : menuCat === c) ? 'bg-brand-600 text-white' : 'bg-stone-100 text-stone-600 hover:bg-stone-200'}`}>
                  {c}
                </button>
              ))}
            </div>

            {/* Menu items grid — fixed height scrollable */}
            <div className="border border-stone-200 rounded-xl overflow-hidden">
              <div className="overflow-y-auto" style={{ maxHeight: '180px' }}>
                {filteredMenu.length === 0
                  ? <p className="text-center py-6 text-stone-400 text-sm">No items</p>
                  : filteredMenu.map(m => (
                    <button key={m._id} onClick={() => addToCart(m)}
                      className="flex items-center justify-between w-full px-4 py-2.5 hover:bg-brand-50 active:bg-brand-100 text-left border-b border-stone-50 last:border-0 transition-colors">
                      <div className="flex items-center gap-2">
                        <span className={`w-2.5 h-2.5 rounded-sm border-2 flex-shrink-0 ${m.isVeg ? 'border-green-600' : 'border-red-500'}`} />
                        <span className="text-sm text-stone-900">{m.name}</span>
                        <span className="text-xs text-stone-400">{m.category}</span>
                      </div>
                      <span className="text-sm font-semibold text-brand-600 ml-2 flex-shrink-0">{formatCurrency(m.price)}</span>
                    </button>
                  ))}
              </div>
            </div>
          </div>

          {/* Cart */}
          {cart.length > 0 && (
            <div>
              <p className="text-sm font-medium text-stone-700 mb-2">Cart</p>
              <div className="border border-stone-200 rounded-xl overflow-hidden">
                <div className="overflow-y-auto" style={{ maxHeight: '150px' }}>
                  {cart.map(c => (
                    <div key={c.menuItemId} className="flex items-center gap-3 px-4 py-2.5 border-b border-stone-50 last:border-0">
                      <span className="text-sm text-stone-900 flex-1 truncate">{c.name}</span>
                      <div className="flex items-center gap-1.5 flex-shrink-0">
                        <button onClick={() => changeQty(c.menuItemId, -1)} className="w-6 h-6 rounded-lg bg-stone-100 hover:bg-stone-200 text-stone-700 font-bold text-sm flex items-center justify-center">−</button>
                        <span className="w-6 text-center text-sm font-semibold">{c.quantity}</span>
                        <button onClick={() => changeQty(c.menuItemId, 1)} className="w-6 h-6 rounded-lg bg-stone-100 hover:bg-stone-200 text-stone-700 font-bold text-sm flex items-center justify-center">+</button>
                      </div>
                      <span className="text-sm font-semibold text-stone-900 w-20 text-right flex-shrink-0">{formatCurrency(c.price * c.quantity)}</span>
                      <button onClick={() => removeItem(c.menuItemId)} className="text-red-400 hover:text-red-600 flex-shrink-0"><X className="w-3.5 h-3.5" /></button>
                    </div>
                  ))}
                </div>
                <div className="bg-stone-50 px-4 py-2 border-t border-stone-200 space-y-1">
                  <div className="flex justify-between text-xs text-stone-500"><span>Subtotal</span><span>{formatCurrency(cartTotal)}</span></div>
                  <div className="flex justify-between text-xs text-stone-500"><span>GST 18%</span><span>{formatCurrency(cartTotal * 0.18)}</span></div>
                  <div className="flex justify-between text-sm font-bold text-stone-900 pt-1 border-t border-stone-200"><span>Total</span><span>{formatCurrency(cartTotal * 1.18)}</span></div>
                </div>
              </div>
            </div>
          )}
        </div>
      </Modal>

      {/* ── View Order Modal ── */}
      {viewModal && (
        <Modal open={!!viewModal} onClose={() => setViewModal(null)} title={`Order: ${viewModal.orderNumber}`}
          footer={<Button variant="secondary" onClick={() => setViewModal(null)}>Close</Button>}>
          <div className="space-y-4">
            <div className="flex items-center justify-between">
              <StatusBadge status={viewModal.status} />
              <span className="text-xs text-stone-400">{formatDateTime(viewModal.createdAt)}</span>
            </div>
            <div className="grid grid-cols-2 gap-2 text-sm">
              <div className="bg-stone-50 rounded-xl p-3"><p className="text-stone-400 text-xs">Table</p><p className="font-semibold">{viewModal.table?.tableNumber ? `Table ${viewModal.table.tableNumber}` : '—'}</p></div>
              <div className="bg-stone-50 rounded-xl p-3"><p className="text-stone-400 text-xs">Type</p><p className="font-semibold">{viewModal.orderType}</p></div>
            </div>
            <div className="divide-y divide-stone-100">
              {viewModal.items.map((i, idx) => (
                <div key={idx} className="flex justify-between py-2.5 text-sm">
                  <span className="text-stone-700">{i.name} <span className="text-stone-400">× {i.quantity}</span></span>
                  <span className="font-semibold">{formatCurrency(i.subtotal)}</span>
                </div>
              ))}
            </div>
            <div className="border-t border-stone-100 pt-3 space-y-1.5">
              <div className="flex justify-between text-sm text-stone-500"><span>Subtotal</span><span>{formatCurrency(viewModal.subtotal)}</span></div>
              <div className="flex justify-between text-sm text-stone-500"><span>GST (18%)</span><span>{formatCurrency(viewModal.gst)}</span></div>
              {viewModal.discount > 0 && <div className="flex justify-between text-sm text-green-600"><span>Discount</span><span>-{formatCurrency(viewModal.discount)}</span></div>}
              <div className="flex justify-between font-bold text-stone-900 pt-1 border-t border-stone-100"><span>Total</span><span>{formatCurrency(viewModal.total)}</span></div>
            </div>
          </div>
        </Modal>
      )}
    </div>
  );
}
