import React, { useEffect, useState } from 'react';
import { Download, RefreshCw, CreditCard } from 'lucide-react';
import { paymentApi } from '../../api';
import { Button, StatusBadge } from '../../components/ui';
import { formatCurrency, formatDateTime } from '../../utils/error';
import toast from 'react-hot-toast';

export default function PaymentsPage() {
  const [payments, setPayments] = useState([]);
  const [loading, setLoading]   = useState(true);
  const [filter, setFilter]     = useState('');

  const load = async () => {
    setLoading(true);
    try {
      const r = await paymentApi.getAll({ status: filter, limit: 50 });
      setPayments(r.data.data.payments);
    } finally { setLoading(false); }
  };

  useEffect(() => { load(); }, [filter]);

  const downloadInvoice = async (orderId, invoiceNumber) => {
    try {
      const res  = await paymentApi.downloadInvoice(orderId);
      const url  = URL.createObjectURL(new Blob([res.data], { type: 'application/pdf' }));
      const link = document.createElement('a');
      link.href = url; link.download = `DineFlow-${invoiceNumber || orderId}.pdf`; link.click();
      URL.revokeObjectURL(url);
    } catch { toast.error('Download failed'); }
  };

  const total = payments.filter(p => p.status === 'paid').reduce((s, p) => s + p.amountRupees, 0);

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-2xl font-display font-bold text-stone-900">Payments</h1>
          <p className="text-stone-500 text-sm">{payments.length} transactions</p>
        </div>
        <Button variant="secondary" size="sm" onClick={load}><RefreshCw className="w-4 h-4"/>Refresh</Button>
      </div>

      {/* Summary */}
      <div className="grid grid-cols-3 gap-4">
        <div className="card p-4"><p className="text-xs text-stone-500">Total collected</p><p className="text-xl font-bold text-green-600 mt-1">{formatCurrency(total)}</p></div>
        <div className="card p-4"><p className="text-xs text-stone-500">Paid orders</p><p className="text-xl font-bold text-stone-900 mt-1">{payments.filter(p=>p.status==='paid').length}</p></div>
        <div className="card p-4"><p className="text-xs text-stone-500">Failed payments</p><p className="text-xl font-bold text-red-600 mt-1">{payments.filter(p=>p.status==='failed').length}</p></div>
      </div>

      {/* Filter */}
      <div className="flex gap-2">
        {['','paid','failed','created','pending'].map(s => (
          <button key={s} onClick={() => setFilter(s)}
            className={`px-3 py-1.5 rounded-xl text-xs font-medium transition-all ${filter===s?'bg-brand-600 text-white':'bg-stone-100 text-stone-600 hover:bg-stone-200'}`}>
            {s || 'All'}
          </button>
        ))}
      </div>

      {loading
        ? <div className="flex justify-center py-16"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin"/></div>
        : (
          <div className="card overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-sm">
                <thead>
                  <tr className="bg-stone-50 border-b border-stone-100">
                    {['Invoice #','Order','Customer','Amount','Method','Status','Date','Actions'].map(h=>
                      <th key={h} className="text-left px-4 py-3 text-xs font-semibold text-stone-500 uppercase whitespace-nowrap">{h}</th>
                    )}
                  </tr>
                </thead>
                <tbody className="divide-y divide-stone-50">
                  {payments.length === 0
                    ? <tr><td colSpan={8} className="px-4 py-12 text-center text-stone-400">No payments found</td></tr>
                    : payments.map(p => (
                      <tr key={p._id} className="hover:bg-stone-50 transition-colors">
                        <td className="px-4 py-3 font-medium text-stone-900 whitespace-nowrap">{p.invoiceNumber || '—'}</td>
                        <td className="px-4 py-3 text-stone-500 whitespace-nowrap">{p.order?.orderNumber || '—'}</td>
                        <td className="px-4 py-3 text-stone-500">{p.customer?.name || 'Guest'}</td>
                        <td className="px-4 py-3 font-semibold">{formatCurrency(p.amountRupees)}</td>
                        <td className="px-4 py-3">
                          <span className="bg-stone-100 text-stone-600 text-xs px-2 py-0.5 rounded-full capitalize">{p.method || 'online'}</span>
                        </td>
                        <td className="px-4 py-3">
                          <span className={`text-xs font-semibold px-2.5 py-1 rounded-full ${p.status==='paid'?'bg-green-100 text-green-700':p.status==='failed'?'bg-red-100 text-red-700':'bg-yellow-100 text-yellow-700'}`}>
                            {p.status}
                          </span>
                        </td>
                        <td className="px-4 py-3 text-stone-400 text-xs whitespace-nowrap">{formatDateTime(p.createdAt)}</td>
                        <td className="px-4 py-3">
                          {p.status === 'paid' && (
                            <button onClick={() => downloadInvoice(p.order?._id || p.order, p.invoiceNumber)}
                              className="p-1.5 hover:bg-brand-50 rounded-lg text-brand-600" title="Download Invoice">
                              <Download className="w-3.5 h-3.5"/>
                            </button>
                          )}
                        </td>
                      </tr>
                    ))
                  }
                </tbody>
              </table>
            </div>
          </div>
        )}
    </div>
  );
}
