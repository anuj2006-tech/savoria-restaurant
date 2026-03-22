import React, { useEffect, useState } from 'react';
import { Plus, Pencil, Trash2, ToggleLeft, ToggleRight, Search } from 'lucide-react';
import { menuApi } from '../api';
import { Button, Modal, Input, Alert } from '../components/ui';
import { useAuth } from '../context/AuthContext';
import { getAxiosError, formatCurrency } from '../utils/error';
import toast from 'react-hot-toast';

const CATS = ['Starters', 'Main Course', 'Drinks', 'Desserts'];

export default function MenuPage() {
  const { user } = useAuth();
  const isAdmin = user?.role === 'admin';
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [cat, setCat] = useState('');
  const [search, setSearch] = useState('');
  const [modal, setModal] = useState(false);
  const [editing, setEditing] = useState(null);
  const [form, setForm] = useState({ name: '', category: 'Starters', price: '', description: '', isVeg: true, isAvailable: true });
  const [img, setImg] = useState(null);
  const [saving, setSaving] = useState(false);
  const [err, setErr] = useState('');

  const load = async () => {
    setLoading(true);
    try { const r = await menuApi.getAll({ category: cat, search }); setItems(r.data.data.items); }
    finally { setLoading(false); }
  };
  useEffect(() => { load(); }, [cat, search]);

  const openAdd = () => { setEditing(null); setForm({ name: '', category: 'Starters', price: '', description: '', isVeg: true, isAvailable: true }); setImg(null); setErr(''); setModal(true); };
  const openEdit = i => { setEditing(i); setForm({ name: i.name, category: i.category, price: i.price, description: i.description || '', isVeg: i.isVeg, isAvailable: i.isAvailable }); setImg(null); setErr(''); setModal(true); };

  const save = async () => {
    if (!form.name || !form.price) return setErr('Name and price are required.');
    setSaving(true); setErr('');
    try {
      const fd = new FormData();
      Object.entries(form).forEach(([k, v]) => fd.append(k, v));
      if (img) fd.append('image', img);
      if (editing) await menuApi.update(editing._id, fd); else await menuApi.create(fd);
      toast.success(editing ? 'Item updated!' : 'Item added!');
      setModal(false); load();
    } catch (e) { setErr(getAxiosError(e)); } finally { setSaving(false); }
  };

  const del = async i => {
    if (!confirm(`Delete "${i.name}"?`)) return;
    try { await menuApi.delete(i._id); toast.success('Deleted'); load(); }
    catch (e) { toast.error(getAxiosError(e)); }
  };

  const toggle = async i => {
    try { await menuApi.toggle(i._id); load(); }
    catch (e) { toast.error(getAxiosError(e)); }
  };

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div><h1 className="text-2xl font-display font-bold text-stone-900">Menu</h1><p className="text-stone-500 text-sm">{items.length} items</p></div>
        {isAdmin && <Button onClick={openAdd} size="sm"><Plus className="w-4 h-4" />Add item</Button>}
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-3">
        <div className="relative flex-1 min-w-48">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-stone-400" />
          <input className="input-field pl-9" placeholder="Search menu…" value={search} onChange={e => setSearch(e.target.value)} />
        </div>
        <div className="flex gap-2">
          <button onClick={() => setCat('')} className={`px-3 py-2 rounded-xl text-xs font-medium transition-all ${!cat ? 'bg-brand-600 text-white' : 'bg-stone-100 text-stone-600 hover:bg-stone-200'}`}>All</button>
          {CATS.map(c => <button key={c} onClick={() => setCat(c)} className={`px-3 py-2 rounded-xl text-xs font-medium transition-all ${cat === c ? 'bg-brand-600 text-white' : 'bg-stone-100 text-stone-600 hover:bg-stone-200'}`}>{c}</button>)}
        </div>
      </div>

      {loading ? <div className="flex justify-center py-16"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" /></div> : (
        <div className="grid sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
          {items.map(item => (
            <div key={item._id} className="card overflow-hidden flex flex-col hover:shadow-md transition-shadow">
              <div className="h-40 bg-stone-100 relative overflow-hidden">
                {item.image ? <img src={item.image} alt={item.name} className="w-full h-full object-cover" /> : <div className="w-full h-full flex items-center justify-center text-5xl">🍽</div>}
                <div className="absolute top-2 left-2">
                  <span className={`w-4 h-4 border-2 rounded inline-flex items-center justify-center ${item.isVeg ? 'border-green-600 bg-white' : 'border-red-500 bg-white'}`}>
                    <span className={`w-2 h-2 rounded-full ${item.isVeg ? 'bg-green-600' : 'bg-red-500'}`} />
                  </span>
                </div>
                {!item.isAvailable && <div className="absolute inset-0 bg-black/50 flex items-center justify-center"><span className="text-white text-xs font-semibold bg-black/60 px-2 py-1 rounded">Unavailable</span></div>}
              </div>
              <div className="p-4 flex-1 flex flex-col">
                <div className="flex items-start justify-between gap-2 mb-1">
                  <p className="font-semibold text-stone-900 text-sm leading-tight">{item.name}</p>
                  <p className="font-bold text-brand-600 text-sm whitespace-nowrap">{formatCurrency(item.price)}</p>
                </div>
                <p className="text-xs text-stone-400 mb-3 flex-1 line-clamp-2">{item.description || 'No description'}</p>
                <div className="flex items-center gap-1 mt-auto pt-2 border-t border-stone-50">
                  <span className="text-xs bg-stone-100 text-stone-500 px-2 py-0.5 rounded-full flex-1">{item.category}</span>
                  {isAdmin && <>
                    <button onClick={() => toggle(item)} className="p-1.5 rounded-lg hover:bg-stone-100 text-stone-400" title="Toggle availability">
                      {item.isAvailable ? <ToggleRight className="w-4 h-4 text-green-500" /> : <ToggleLeft className="w-4 h-4" />}
                    </button>
                    <button onClick={() => openEdit(item)} className="p-1.5 rounded-lg hover:bg-stone-100 text-stone-400"><Pencil className="w-4 h-4" /></button>
                    <button onClick={() => del(item)} className="p-1.5 rounded-lg hover:bg-red-50 text-red-400"><Trash2 className="w-4 h-4" /></button>
                  </>}
                </div>
              </div>
            </div>
          ))}
          {items.length === 0 && <div className="col-span-full text-center py-16 text-stone-400">No menu items found.</div>}
        </div>
      )}

      <Modal open={modal} onClose={() => setModal(false)} title={editing ? 'Edit item' : 'Add menu item'}
        footer={<div className="flex justify-end gap-2"><Button variant="secondary" onClick={() => setModal(false)}>Cancel</Button><Button loading={saving} onClick={save}>{editing ? 'Update' : 'Add item'}</Button></div>}>
        <div className="space-y-3">
          {err && <Alert message={err} />}
          <Input label="Item name" value={form.name} onChange={e => setForm({ ...form, name: e.target.value })} placeholder="e.g. Butter Chicken" />
          <div className="grid grid-cols-2 gap-3">
            <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Category</label>
              <select className="input-field" value={form.category} onChange={e => setForm({ ...form, category: e.target.value })}>
                {CATS.map(c => <option key={c}>{c}</option>)}
              </select></div>
            <Input label="Price (₹)" type="number" min="0" value={form.price} onChange={e => setForm({ ...form, price: e.target.value })} placeholder="0" />
          </div>
          <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Description</label>
            <textarea className="input-field resize-none" rows={2} value={form.description} onChange={e => setForm({ ...form, description: e.target.value })} placeholder="Short description…" /></div>
          <div className="flex gap-4">
            <label className="flex items-center gap-2 cursor-pointer text-sm text-stone-700"><input type="checkbox" checked={form.isVeg} onChange={e => setForm({ ...form, isVeg: e.target.checked })} className="rounded" /> Vegetarian</label>
            <label className="flex items-center gap-2 cursor-pointer text-sm text-stone-700"><input type="checkbox" checked={form.isAvailable} onChange={e => setForm({ ...form, isAvailable: e.target.checked })} className="rounded" /> Available</label>
          </div>
          <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Image (optional)</label>
            <input type="file" accept="image/jpeg,image/png,image/webp" className="input-field text-sm" onChange={e => setImg(e.target.files[0])} /></div>
        </div>
      </Modal>
    </div>
  );
}
