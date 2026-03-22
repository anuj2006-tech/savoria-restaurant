import React, { useEffect, useState } from 'react';
import { Plus, Pencil, Trash2, AlertTriangle, RefreshCw, Package } from 'lucide-react';
import { inventoryApi } from '../api';
import { Button, Modal, Input, Alert, StatCard } from '../components/ui';
import { getAxiosError } from '../utils/error';
import toast from 'react-hot-toast';

const CATS = ['Vegetables', 'Dairy', 'Meat', 'Beverages', 'Spices', 'Grains', 'Other'];
const UNITS = ['kg', 'g', 'L', 'ml', 'pcs', 'dozen'];

export default function InventoryPage() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [cat, setCat] = useState('');
  const [showLow, setShowLow] = useState(false);
  const [modal, setModal] = useState(false);
  const [restockModal, setRestockModal] = useState(null);
  const [editing, setEditing] = useState(null);
  const [form, setForm] = useState({ name: '', category: 'Other', quantity: '', unit: 'kg', minStock: '', costPerUnit: '', supplier: '' });
  const [restockQty, setRestockQty] = useState('');
  const [saving, setSaving] = useState(false);
  const [err, setErr] = useState('');

  const load = async () => {
    setLoading(true);
    try { const r = await inventoryApi.getAll({ category: cat }); setItems(r.data.data.items); }
    finally { setLoading(false); }
  };
  useEffect(() => { load(); }, [cat]);

  const displayed = showLow ? items.filter(i => i.quantity <= i.minStock) : items;
  const lowCount = items.filter(i => i.quantity <= i.minStock).length;

  const open = i => {
    setEditing(i || null);
    setForm(i ? { name: i.name, category: i.category, quantity: i.quantity, unit: i.unit, minStock: i.minStock, costPerUnit: i.costPerUnit || '', supplier: i.supplier || '' }
               : { name: '', category: 'Other', quantity: '', unit: 'kg', minStock: '', costPerUnit: '', supplier: '' });
    setErr(''); setModal(true);
  };

  const save = async () => {
    if (!form.name || !form.quantity || !form.minStock) return setErr('Name, quantity and min stock are required.');
    setSaving(true); setErr('');
    try {
      const d = { ...form, quantity: parseFloat(form.quantity), minStock: parseFloat(form.minStock), costPerUnit: parseFloat(form.costPerUnit) || 0 };
      if (editing) await inventoryApi.update(editing._id, d); else await inventoryApi.create(d);
      toast.success(editing ? 'Updated!' : 'Item added!');
      setModal(false); load();
    } catch (e) { setErr(getAxiosError(e)); } finally { setSaving(false); }
  };

  const del = async i => { if (!confirm('Delete this item?')) return; try { await inventoryApi.delete(i._id); toast.success('Deleted'); load(); } catch (e) { toast.error(getAxiosError(e)); } };

  const restock = async () => {
    if (!restockQty || parseFloat(restockQty) <= 0) return;
    try { await inventoryApi.restock(restockModal._id, parseFloat(restockQty)); toast.success(`Restocked ${restockQty} ${restockModal.unit}`); setRestockModal(null); load(); }
    catch (e) { toast.error(getAxiosError(e)); }
  };

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-2xl font-display font-bold text-stone-900">Inventory</h1>
          <p className="text-stone-500 text-sm">{items.length} items{lowCount > 0 && <span className="text-red-500 font-semibold"> · ⚠ {lowCount} low stock</span>}</p>
        </div>
        <Button size="sm" onClick={() => open()}><Plus className="w-4 h-4" />Add Item</Button>
      </div>

      {/* Filters */}
      <div className="flex gap-3 flex-wrap items-center">
        <select className="input-field w-auto" value={cat} onChange={e => setCat(e.target.value)}>
          <option value="">All Categories</option>
          {CATS.map(c => <option key={c}>{c}</option>)}
        </select>
        <label className="flex items-center gap-2 text-sm cursor-pointer font-medium text-stone-700">
          <input type="checkbox" checked={showLow} onChange={e => setShowLow(e.target.checked)} className="rounded" />
          Show low stock only {lowCount > 0 && <span className="bg-red-100 text-red-600 text-xs px-2 py-0.5 rounded-full">{lowCount}</span>}
        </label>
      </div>

      {loading ? <div className="flex justify-center py-12"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" /></div> : (
        <div className="card overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead><tr className="bg-stone-50 border-b border-stone-100">
                {['Item', 'Category', 'Stock', 'Min Stock', 'Unit', 'Cost/Unit', 'Supplier', 'Actions'].map(h => (
                  <th key={h} className="text-left px-4 py-3 text-xs font-semibold text-stone-500 uppercase whitespace-nowrap">{h}</th>
                ))}
              </tr></thead>
              <tbody className="divide-y divide-stone-50">
                {displayed.length === 0
                  ? <tr><td colSpan={8} className="text-center py-12 text-stone-400">No items found</td></tr>
                  : displayed.map(i => (
                    <tr key={i._id} className={`hover:bg-stone-50 transition-colors ${i.quantity <= i.minStock ? 'bg-red-50/40' : ''}`}>
                      <td className="px-4 py-3">
                        <div className="flex items-center gap-2">
                          {i.quantity <= i.minStock && <AlertTriangle className="w-4 h-4 text-red-400 flex-shrink-0" />}
                          <span className="font-medium text-stone-900">{i.name}</span>
                        </div>
                      </td>
                      <td className="px-4 py-3 text-stone-500">{i.category}</td>
                      <td className="px-4 py-3 font-semibold" style={{ color: i.quantity <= i.minStock ? '#dc2626' : '#1c1917' }}>{i.quantity}</td>
                      <td className="px-4 py-3 text-stone-500">{i.minStock}</td>
                      <td className="px-4 py-3 text-stone-500">{i.unit}</td>
                      <td className="px-4 py-3 text-stone-500">{i.costPerUnit > 0 ? `₹${i.costPerUnit}` : '—'}</td>
                      <td className="px-4 py-3 text-stone-500">{i.supplier || '—'}</td>
                      <td className="px-4 py-3">
                        <div className="flex items-center gap-1">
                          <button onClick={() => { setRestockModal(i); setRestockQty(''); }} className="p-1.5 hover:bg-green-50 rounded-lg text-green-600" title="Restock"><RefreshCw className="w-3.5 h-3.5" /></button>
                          <button onClick={() => open(i)} className="p-1.5 hover:bg-stone-100 rounded-lg text-stone-400"><Pencil className="w-3.5 h-3.5" /></button>
                          <button onClick={() => del(i)} className="p-1.5 hover:bg-red-50 rounded-lg text-red-400"><Trash2 className="w-3.5 h-3.5" /></button>
                        </div>
                      </td>
                    </tr>
                  ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      <Modal open={modal} onClose={() => setModal(false)} title={editing ? 'Edit Item' : 'Add Inventory Item'}
        footer={<div className="flex justify-end gap-2"><Button variant="secondary" onClick={() => setModal(false)}>Cancel</Button><Button loading={saving} onClick={save}>{editing ? 'Update' : 'Add'}</Button></div>}>
        <div className="space-y-3">
          {err && <Alert message={err} />}
          <Input label="Item name" value={form.name} onChange={e => setForm({ ...form, name: e.target.value })} placeholder="e.g. Basmati Rice" />
          <div className="grid grid-cols-2 gap-3">
            <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Category</label>
              <select className="input-field" value={form.category} onChange={e => setForm({ ...form, category: e.target.value })}>{CATS.map(c => <option key={c}>{c}</option>)}</select></div>
            <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Unit</label>
              <select className="input-field" value={form.unit} onChange={e => setForm({ ...form, unit: e.target.value })}>{UNITS.map(u => <option key={u}>{u}</option>)}</select></div>
          </div>
          <div className="grid grid-cols-3 gap-3">
            <Input label="Quantity" type="number" min="0" value={form.quantity} onChange={e => setForm({ ...form, quantity: e.target.value })} />
            <Input label="Min Stock" type="number" min="0" value={form.minStock} onChange={e => setForm({ ...form, minStock: e.target.value })} />
            <Input label="Cost/unit (₹)" type="number" min="0" value={form.costPerUnit} onChange={e => setForm({ ...form, costPerUnit: e.target.value })} />
          </div>
          <Input label="Supplier (optional)" value={form.supplier} onChange={e => setForm({ ...form, supplier: e.target.value })} placeholder="Supplier name" />
        </div>
      </Modal>

      <Modal open={!!restockModal} onClose={() => setRestockModal(null)} title={`Restock: ${restockModal?.name}`}
        footer={<div className="flex justify-end gap-2"><Button variant="secondary" onClick={() => setRestockModal(null)}>Cancel</Button><Button onClick={restock}>Restock</Button></div>}>
        <div className="space-y-3">
          <div className="bg-stone-50 rounded-xl p-3 text-sm"><span className="text-stone-500">Current stock: </span><span className="font-semibold">{restockModal?.quantity} {restockModal?.unit}</span></div>
          <Input label={`Add quantity (${restockModal?.unit})`} type="number" min="0.1" step="0.1" value={restockQty} onChange={e => setRestockQty(e.target.value)} placeholder="0" />
        </div>
      </Modal>
    </div>
  );
}
