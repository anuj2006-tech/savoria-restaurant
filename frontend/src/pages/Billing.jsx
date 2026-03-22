import React, { useEffect, useState } from 'react';
import { Plus, Download, Receipt } from 'lucide-react';
import { billingApi, orderApi } from '../api';
import { Button, Modal, Alert } from '../components/ui';
import { getAxiosError, formatCurrency, formatDateTime } from '../utils/error';
import toast from 'react-hot-toast';

export default function BillingPage() {
  const [bills, setBills] = useState([]);
  const [loading, setLoading] = useState(true);
  const [modal, setModal] = useState(false);
  const [unbilledOrders, setUnbilledOrders] = useState([]);
  const [selectedOrder, setSelectedOrder] = useState(null);
  const [form, setForm] = useState({ orderId: '', paymentMethod: 'Cash', discount: 0 });
  const [saving, setSaving] = useState(false);
  const [err, setErr] = useState('');

  const load = async () => {
    setLoading(true);
    try { const r = await billingApi.getAll(); setBills(r.data.data.bills); }
    finally { setLoading(false); }
  };
  useEffect(() => { load(); }, []);

  const openModal = async () => {
    try {
      const r = await orderApi.getAll({ limit: 50 });
      const unbilled = r.data.data.orders.filter(o => !o.isPaid && o.status !== 'Cancelled');
      setUnbilledOrders(unbilled);
    } catch (e) { setUnbilledOrders([]); }
    setForm({ orderId: '', paymentMethod: 'Cash', discount: 0 });
    setSelectedOrder(null); setErr(''); setModal(true);
  };

  const handleOrderSelect = e => {
    const id = e.target.value;
    const order = unbilledOrders.find(o => o._id === id);
    setForm(f => ({ ...f, orderId: id }));
    setSelectedOrder(order || null);
  };

  const generate = async () => {
    if (!form.orderId) return setErr('Please select an order.');
    setSaving(true); setErr('');
    try {
      await billingApi.generate(form);
      toast.success('Bill generated successfully!');
      setModal(false); load();
    } catch (e) { setErr(getAxiosError(e)); } finally { setSaving(false); }
  };

  const downloadPDF = async (id, billNumber) => {
    try {
      const r = await billingApi.downloadPDF(id);
      const url = URL.createObjectURL(new Blob([r.data], { type: 'application/pdf' }));
      const a = document.createElement('a'); a.href = url;
      a.download = `invoice-${billNumber}.pdf`; a.click();
      URL.revokeObjectURL(url);
      toast.success('PDF downloaded!');
    } catch (e) { toast.error('Failed to download PDF'); }
  };

  const gst = selectedOrder ? selectedOrder.subtotal * 0.18 : 0;
  const discount = parseFloat(form.discount) || 0;
  const previewTotal = selectedOrder ? selectedOrder.subtotal + gst - discount : 0;

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div><h1 className="text-2xl font-display font-bold text-stone-900">Billing</h1><p className="text-stone-500 text-sm">{bills.length} bills generated</p></div>
        <Button size="sm" onClick={openModal}><Plus className="w-4 h-4" />Generate Bill</Button>
      </div>

      {loading ? <div className="flex justify-center py-16"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" /></div> : (
        <div className="card overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead><tr className="bg-stone-50 border-b border-stone-100">
                {['Bill No.', 'Customer', 'Items', 'Subtotal', 'GST', 'Discount', 'Total', 'Payment', 'Date', 'PDF'].map(h => (
                  <th key={h} className="text-left px-4 py-3 text-xs font-semibold text-stone-500 uppercase whitespace-nowrap">{h}</th>
                ))}
              </tr></thead>
              <tbody className="divide-y divide-stone-50">
                {bills.length === 0
                  ? <tr><td colSpan={10} className="text-center py-12 text-stone-400">No bills yet</td></tr>
                  : bills.map(b => (
                    <tr key={b._id} className="hover:bg-stone-50">
                      <td className="px-4 py-3 font-mono text-xs font-semibold text-stone-900">{b.billNumber}</td>
                      <td className="px-4 py-3 text-stone-600">{b.customer?.name || 'Walk-in'}</td>
                      <td className="px-4 py-3 text-stone-500">{b.items?.length || 0}</td>
                      <td className="px-4 py-3">{formatCurrency(b.subtotal)}</td>
                      <td className="px-4 py-3 text-stone-500">{formatCurrency(b.gstAmount)}</td>
                      <td className="px-4 py-3 text-green-600">{b.discount > 0 ? `-${formatCurrency(b.discount)}` : '—'}</td>
                      <td className="px-4 py-3 font-bold text-stone-900">{formatCurrency(b.total)}</td>
                      <td className="px-4 py-3"><span className="bg-stone-100 text-stone-600 text-xs px-2.5 py-1 rounded-full">{b.paymentMethod}</span></td>
                      <td className="px-4 py-3 text-stone-400 text-xs whitespace-nowrap">{formatDateTime(b.createdAt)}</td>
                      <td className="px-4 py-3">
                        <button onClick={() => downloadPDF(b._id, b.billNumber)} className="p-1.5 hover:bg-brand-50 rounded-lg text-brand-500" title="Download PDF">
                          <Download className="w-4 h-4" />
                        </button>
                      </td>
                    </tr>
                  ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      <Modal open={modal} onClose={() => setModal(false)} title="Generate Bill"
        footer={<div className="flex justify-end gap-2"><Button variant="secondary" onClick={() => setModal(false)}>Cancel</Button><Button loading={saving} onClick={generate}>Generate Bill</Button></div>}>
        <div className="space-y-4">
          {err && <Alert message={err} />}
          <div>
            <label className="block text-sm font-medium text-stone-700 mb-1.5">Select Order</label>
            <select className="input-field" value={form.orderId} onChange={handleOrderSelect}>
              <option value="">Choose an order…</option>
              {unbilledOrders.map(o => <option key={o._id} value={o._id}>{o.orderNumber} — {formatCurrency(o.total)} ({o.status})</option>)}
            </select>
          </div>
          <div>
            <label className="block text-sm font-medium text-stone-700 mb-1.5">Payment Method</label>
            <div className="grid grid-cols-4 gap-2">
              {['Cash', 'UPI', 'Card', 'Online'].map(p => (
                <button key={p} onClick={() => setForm(f => ({ ...f, paymentMethod: p }))}
                  className={`py-2.5 rounded-xl text-sm font-medium border transition-all ${form.paymentMethod === p ? 'bg-brand-600 text-white border-brand-600' : 'bg-white text-stone-700 border-stone-200 hover:border-brand-300'}`}>
                  {p}
                </button>
              ))}
            </div>
          </div>
          <div>
            <label className="block text-sm font-medium text-stone-700 mb-1.5">Discount (₹)</label>
            <input type="number" className="input-field" min="0" value={form.discount} onChange={e => setForm(f => ({ ...f, discount: e.target.value }))} placeholder="0" />
          </div>
          {selectedOrder && (
            <div className="bg-stone-50 rounded-xl p-4 space-y-2 text-sm">
              <p className="font-semibold text-stone-700 mb-2">Bill Preview</p>
              <div className="flex justify-between text-stone-500"><span>Subtotal</span><span>{formatCurrency(selectedOrder.subtotal)}</span></div>
              <div className="flex justify-between text-stone-500"><span>GST (18%)</span><span>{formatCurrency(gst)}</span></div>
              {discount > 0 && <div className="flex justify-between text-green-600"><span>Discount</span><span>-{formatCurrency(discount)}</span></div>}
              <div className="flex justify-between font-bold text-stone-900 pt-2 border-t border-stone-200"><span>Total</span><span>{formatCurrency(previewTotal)}</span></div>
            </div>
          )}
        </div>
      </Modal>
    </div>
  );
}
