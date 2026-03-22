import React, { useEffect, useState } from 'react';
import { Search, Eye, Star, Tag, Users } from 'lucide-react';
import { customerApi } from '../api';
import { Button, Modal, Input, Alert, RoleBadge } from '../components/ui';
import { getAxiosError, formatCurrency, formatDate } from '../utils/error';
import toast from 'react-hot-toast';

export default function CustomersPage() {
  const [customers, setCustomers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [detail, setDetail] = useState(null);
  const [loyaltyModal, setLoyaltyModal] = useState(null);
  const [discountModal, setDiscountModal] = useState(null);
  const [pts, setPts] = useState('');
  const [loyaltyAction, setLoyaltyAction] = useState('add');
  const [discount, setDiscount] = useState('');
  const [saving, setSaving] = useState(false);

  const load = async () => {
    setLoading(true);
    try { const r = await customerApi.getAll({ search }); setCustomers(r.data.data.customers); }
    finally { setLoading(false); }
  };
  useEffect(() => { const t = setTimeout(load, 300); return () => clearTimeout(t); }, [search]);

  const viewDetail = async c => {
    try { const r = await customerApi.getById(c._id); setDetail(r.data.data); }
    catch (e) { toast.error(getAxiosError(e)); }
  };

  const updateLoyalty = async () => {
    if (!pts || parseFloat(pts) <= 0) return;
    setSaving(true);
    try { await customerApi.updateLoyalty(loyaltyModal._id, { points: parseFloat(pts), action: loyaltyAction }); toast.success('Loyalty points updated!'); setLoyaltyModal(null); load(); }
    catch (e) { toast.error(getAxiosError(e)); } finally { setSaving(false); }
  };

  const applyDiscount = async () => {
    setSaving(true);
    try { await customerApi.applyDiscount(discountModal._id, { discountPercent: parseFloat(discount) || 0 }); toast.success('Discount applied!'); setDiscountModal(null); load(); }
    catch (e) { toast.error(getAxiosError(e)); } finally { setSaving(false); }
  };

  const totalSpend = customers.reduce((s, c) => s + (c.totalSpend || 0), 0);
  const totalPoints = customers.reduce((s, c) => s + (c.loyaltyPoints || 0), 0);

  return (
    <div className="space-y-6 animate-fade-in">
      <div><h1 className="text-2xl font-display font-bold text-stone-900">Customers</h1><p className="text-stone-500 text-sm">{customers.length} registered customers</p></div>

      {/* Summary */}
      <div className="grid grid-cols-3 gap-4">
        <div className="card p-4 flex items-center gap-3"><div className="w-10 h-10 bg-blue-50 rounded-xl flex items-center justify-center"><Users className="w-5 h-5 text-blue-600" /></div><div><p className="text-xl font-bold text-stone-900">{customers.length}</p><p className="text-xs text-stone-500">Total customers</p></div></div>
        <div className="card p-4 flex items-center gap-3"><div className="w-10 h-10 bg-green-50 rounded-xl flex items-center justify-center"><span className="text-green-600 font-bold text-sm">₹</span></div><div><p className="text-xl font-bold text-stone-900">{formatCurrency(totalSpend)}</p><p className="text-xs text-stone-500">Total revenue</p></div></div>
        <div className="card p-4 flex items-center gap-3"><div className="w-10 h-10 bg-yellow-50 rounded-xl flex items-center justify-center"><Star className="w-5 h-5 text-yellow-500" /></div><div><p className="text-xl font-bold text-stone-900">{totalPoints.toLocaleString()}</p><p className="text-xs text-stone-500">Total loyalty points</p></div></div>
      </div>

      {/* Search */}
      <div className="relative"><Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-stone-400" /><input className="input-field pl-9" placeholder="Search by name or email…" value={search} onChange={e => setSearch(e.target.value)} /></div>

      {loading ? <div className="flex justify-center py-12"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" /></div> : (
        <div className="card overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead><tr className="bg-stone-50 border-b border-stone-100">
                {['Customer', 'Email', 'Phone', 'Loyalty Pts', 'Discount', 'Total Spend', 'Joined', 'Actions'].map(h => (
                  <th key={h} className="text-left px-4 py-3 text-xs font-semibold text-stone-500 uppercase whitespace-nowrap">{h}</th>
                ))}
              </tr></thead>
              <tbody className="divide-y divide-stone-50">
                {customers.length === 0
                  ? <tr><td colSpan={8} className="text-center py-12 text-stone-400">No customers found</td></tr>
                  : customers.map(c => (
                    <tr key={c._id} className="hover:bg-stone-50 transition-colors">
                      <td className="px-4 py-3">
                        <div className="flex items-center gap-2">
                          <div className="w-8 h-8 bg-brand-100 rounded-full flex items-center justify-center text-brand-700 font-bold text-xs flex-shrink-0">{c.name.charAt(0).toUpperCase()}</div>
                          <span className="font-medium text-stone-900">{c.name}</span>
                        </div>
                      </td>
                      <td className="px-4 py-3 text-stone-500">{c.email}</td>
                      <td className="px-4 py-3 text-stone-500">{c.phone || '—'}</td>
                      <td className="px-4 py-3"><span className="font-semibold text-brand-600">{c.loyaltyPoints || 0}</span></td>
                      <td className="px-4 py-3">{c.discountPercent > 0 ? <span className="text-green-600 font-semibold">{c.discountPercent}%</span> : '—'}</td>
                      <td className="px-4 py-3 font-semibold">{formatCurrency(c.totalSpend || 0)}</td>
                      <td className="px-4 py-3 text-stone-400 text-xs whitespace-nowrap">{formatDate(c.createdAt)}</td>
                      <td className="px-4 py-3">
                        <div className="flex items-center gap-1">
                          <button onClick={() => viewDetail(c)} className="p-1.5 hover:bg-stone-100 rounded-lg text-stone-400" title="View details"><Eye className="w-3.5 h-3.5" /></button>
                          <button onClick={() => { setLoyaltyModal(c); setPts(''); setLoyaltyAction('add'); }} className="p-1.5 hover:bg-yellow-50 rounded-lg text-yellow-500" title="Loyalty points"><Star className="w-3.5 h-3.5" /></button>
                          <button onClick={() => { setDiscountModal(c); setDiscount(c.discountPercent || ''); }} className="p-1.5 hover:bg-green-50 rounded-lg text-green-500" title="Apply discount"><Tag className="w-3.5 h-3.5" /></button>
                        </div>
                      </td>
                    </tr>
                  ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Detail Modal */}
      {detail && (
        <Modal open={!!detail} onClose={() => setDetail(null)} title={detail.customer?.name}
          footer={<Button variant="secondary" onClick={() => setDetail(null)}>Close</Button>}>
          <div className="space-y-4">
            <div className="grid grid-cols-2 gap-3">
              <div className="bg-brand-50 rounded-xl p-3 text-center"><p className="text-2xl font-bold text-brand-700">{detail.customer?.loyaltyPoints || 0}</p><p className="text-xs text-stone-500 mt-0.5">Loyalty points</p></div>
              <div className="bg-stone-50 rounded-xl p-3 text-center"><p className="text-2xl font-bold text-stone-900">{formatCurrency(detail.stats?.totalSpend || 0)}</p><p className="text-xs text-stone-500 mt-0.5">Total spend</p></div>
            </div>
            <div>
              <p className="text-sm font-semibold text-stone-700 mb-2">Recent Orders ({detail.orders?.length || 0})</p>
              {detail.orders?.length === 0
                ? <p className="text-sm text-stone-400 text-center py-4">No orders yet</p>
                : <div className="space-y-1.5 max-h-48 overflow-y-auto">
                  {detail.orders?.map(o => (
                    <div key={o._id} className="flex justify-between items-center text-sm bg-stone-50 rounded-lg px-3 py-2">
                      <span className="font-mono text-xs text-stone-600">{o.orderNumber}</span>
                      <span className="font-semibold">{formatCurrency(o.total)}</span>
                    </div>
                  ))}
                </div>}
            </div>
          </div>
        </Modal>
      )}

      {/* Loyalty Modal */}
      <Modal open={!!loyaltyModal} onClose={() => setLoyaltyModal(null)} title={`Loyalty Points — ${loyaltyModal?.name}`}
        footer={<div className="flex justify-end gap-2"><Button variant="secondary" onClick={() => setLoyaltyModal(null)}>Cancel</Button><Button loading={saving} onClick={updateLoyalty}>Update Points</Button></div>}>
        <div className="space-y-3">
          <div className="bg-stone-50 rounded-xl p-3 text-sm"><span className="text-stone-500">Current balance: </span><span className="font-bold text-brand-600">{loyaltyModal?.loyaltyPoints || 0} points</span></div>
          <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Action</label>
            <div className="grid grid-cols-2 gap-2">
              {['add', 'deduct'].map(a => (
                <button key={a} onClick={() => setLoyaltyAction(a)}
                  className={`py-2 rounded-xl text-sm font-medium border transition-all ${loyaltyAction === a ? 'bg-brand-600 text-white border-brand-600' : 'bg-white text-stone-700 border-stone-200'}`}>
                  {a === 'add' ? '+ Add Points' : '− Deduct Points'}
                </button>
              ))}
            </div></div>
          <Input label="Points" type="number" min="1" value={pts} onChange={e => setPts(e.target.value)} placeholder="Enter points" />
        </div>
      </Modal>

      {/* Discount Modal */}
      <Modal open={!!discountModal} onClose={() => setDiscountModal(null)} title={`Discount — ${discountModal?.name}`}
        footer={<div className="flex justify-end gap-2"><Button variant="secondary" onClick={() => setDiscountModal(null)}>Cancel</Button><Button loading={saving} onClick={applyDiscount}>Apply Discount</Button></div>}>
        <div className="space-y-3">
          <div className="bg-stone-50 rounded-xl p-3 text-sm"><span className="text-stone-500">Current discount: </span><span className="font-bold text-green-600">{discountModal?.discountPercent || 0}%</span></div>
          <Input label="Discount %" type="number" min="0" max="100" value={discount} onChange={e => setDiscount(e.target.value)} placeholder="e.g. 10" />
          <p className="text-xs text-stone-400">Set to 0 to remove discount. Applied automatically on customer's next bill.</p>
        </div>
      </Modal>
    </div>
  );
}
