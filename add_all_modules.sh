#!/usr/bin/env bash
# ============================================================
#  Savoria — Add ALL 12 Module Pages to Frontend
#  Run from inside savoria-restaurant folder:
#  bash add_all_modules.sh
# ============================================================
set -e
CYAN='\033[0;36m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BOLD='\033[1m'; NC='\033[0m'
log() { echo -e "${CYAN}▶ $1${NC}"; }
ok()  { echo -e "${GREEN}✔ $1${NC}"; }
warn(){ echo -e "${YELLOW}⚠ $1${NC}"; }

# Detect project root
if [ -f "frontend/src/App.jsx" ]; then ROOT="."
elif [ -f "../frontend/src/App.jsx" ]; then ROOT=".."
else echo "❌ Run this from inside the savoria-restaurant folder."; exit 1; fi

FE="$ROOT/frontend/src"
log "Project root: $ROOT"

mkdir -p "$FE/pages/admin"
mkdir -p "$FE/pages/staff"
mkdir -p "$FE/pages/customer"

# ─────────────────────────────────────────────────────────────
# 1. FIXED MODAL + UI COMPONENTS
# ─────────────────────────────────────────────────────────────
log "Module 1 — Updating UI components (fixed Modal)..."
cat > "$FE/components/ui/index.jsx" << 'EOF'
import React from 'react';
import { clsx } from 'clsx';

export const Input = React.forwardRef(({ label, error, icon, rightElement, className, id, ...props }, ref) => {
  const iid = id || label?.toLowerCase().replace(/\s/g, '-');
  return (
    <div className="w-full">
      {label && <label htmlFor={iid} className="block text-sm font-medium text-stone-700 mb-1.5">{label}</label>}
      <div className="relative">
        {icon && <div className="absolute left-3 top-1/2 -translate-y-1/2 text-stone-400 pointer-events-none">{icon}</div>}
        <input ref={ref} id={iid} className={clsx('input-field', icon && 'pl-10', rightElement && 'pr-12', error && 'error', className)} {...props} />
        {rightElement && <div className="absolute right-3 top-1/2 -translate-y-1/2">{rightElement}</div>}
      </div>
      {error && <p className="mt-1.5 text-xs text-red-500">{error}</p>}
    </div>
  );
});
Input.displayName = 'Input';

export const Button = ({ variant = 'primary', size = 'md', loading, fullWidth, children, className, disabled, ...props }) => (
  <button
    className={clsx(
      'inline-flex items-center justify-center gap-2 font-semibold rounded-xl transition-all focus:outline-none focus:ring-2 focus:ring-offset-2 disabled:opacity-50 disabled:cursor-not-allowed',
      {
        'bg-brand-600 hover:bg-brand-700 text-white focus:ring-brand-500': variant === 'primary',
        'bg-white hover:bg-stone-50 text-stone-700 border border-stone-200 focus:ring-stone-400': variant === 'secondary',
        'hover:bg-stone-100 text-stone-600': variant === 'ghost',
        'bg-red-500 hover:bg-red-600 text-white focus:ring-red-400': variant === 'danger',
        'px-3 py-1.5 text-xs': size === 'sm',
        'px-4 py-2.5 text-sm': size === 'md',
        'px-6 py-3 text-base': size === 'lg',
        'w-full': fullWidth,
      },
      className
    )}
    disabled={disabled || loading}
    {...props}
  >
    {loading && (
      <svg className="animate-spin h-4 w-4" fill="none" viewBox="0 0 24 24">
        <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
        <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
      </svg>
    )}
    {children}
  </button>
);

export const RoleBadge = ({ role }) => {
  const m = { admin: 'badge-admin', staff: 'badge-staff', customer: 'badge-customer' };
  return <span className={m[role]}>{role?.charAt(0).toUpperCase() + role?.slice(1)}</span>;
};

export const StatusBadge = ({ status }) => {
  const m = {
    Pending:   'status-pending',
    Preparing: 'status-preparing',
    Served:    'status-served',
    Completed: 'status-completed',
    Cancelled: 'status-cancelled',
    Available: 'bg-green-100 text-green-700 text-xs font-semibold px-2.5 py-1 rounded-full',
    Occupied:  'bg-red-100 text-red-700 text-xs font-semibold px-2.5 py-1 rounded-full',
    Reserved:  'bg-yellow-100 text-yellow-700 text-xs font-semibold px-2.5 py-1 rounded-full',
    Cleaning:  'bg-blue-100 text-blue-700 text-xs font-semibold px-2.5 py-1 rounded-full',
  };
  return <span className={m[status] || 'bg-stone-100 text-stone-600 text-xs font-semibold px-2.5 py-1 rounded-full'}>{status}</span>;
};

export const Alert = ({ type = 'error', message }) => {
  const s = {
    error:   'bg-red-50 text-red-700 border-red-200',
    success: 'bg-green-50 text-green-700 border-green-200',
    warning: 'bg-amber-50 text-amber-700 border-amber-200',
    info:    'bg-blue-50 text-blue-700 border-blue-200',
  };
  return <div className={clsx('border rounded-xl px-4 py-3 text-sm font-medium', s[type])}>{message}</div>;
};

/* Modal — header + scrollable body + sticky footer */
export const Modal = ({ open, onClose, title, children, footer }) => {
  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
      <div className="fixed inset-0 bg-black/40" onClick={onClose} />
      <div className="relative bg-white rounded-2xl shadow-2xl w-full max-w-lg z-10 flex flex-col" style={{ maxHeight: '90vh' }}>
        <div className="flex items-center justify-between px-6 pt-5 pb-4 border-b border-stone-100 flex-shrink-0">
          <h3 className="text-lg font-semibold text-stone-900">{title}</h3>
          <button onClick={onClose} className="text-stone-400 hover:text-stone-600 text-xl leading-none">✕</button>
        </div>
        <div className="overflow-y-auto flex-1 px-6 py-4">{children}</div>
        {footer && (
          <div className="px-6 py-4 border-t border-stone-100 flex-shrink-0 bg-white rounded-b-2xl">{footer}</div>
        )}
      </div>
    </div>
  );
};

export const StatCard = ({ label, value, sub, icon, color }) => (
  <div className="card p-5 flex items-start justify-between">
    <div>
      <p className="text-sm text-stone-500 font-medium">{label}</p>
      <p className="text-2xl font-bold text-stone-900 mt-1">{value}</p>
      {sub && <p className="text-xs text-stone-400 mt-0.5">{sub}</p>}
    </div>
    <div className={`w-10 h-10 rounded-xl flex items-center justify-center ${color}`}>{icon}</div>
  </div>
);
EOF
ok "UI components updated"

# ─────────────────────────────────────────────────────────────
# 2. MENU MANAGEMENT
# ─────────────────────────────────────────────────────────────
log "Module 2 — Menu Management..."
cat > "$FE/pages/Menu.jsx" << 'EOF'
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
EOF
ok "Module 2: Menu done"

# ─────────────────────────────────────────────────────────────
# 3. ORDER MANAGEMENT (with working place order)
# ─────────────────────────────────────────────────────────────
log "Module 3 — Order Management..."
cat > "$FE/pages/Orders.jsx" << 'EOF'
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
EOF
ok "Module 3: Orders done"

# ─────────────────────────────────────────────────────────────
# 4. BILLING SYSTEM
# ─────────────────────────────────────────────────────────────
log "Module 4 — Billing System..."
cat > "$FE/pages/Billing.jsx" << 'EOF'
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
EOF
ok "Module 4: Billing done"

# ─────────────────────────────────────────────────────────────
# 5. TABLE MANAGEMENT
# ─────────────────────────────────────────────────────────────
log "Module 5 — Table Management..."
cat > "$FE/pages/Tables.jsx" << 'EOF'
import React, { useEffect, useState } from 'react';
import { Plus, Pencil, Trash2, QrCode } from 'lucide-react';
import { tableApi } from '../api';
import { Button, Modal, Input, Alert, StatusBadge } from '../components/ui';
import { useAuth } from '../context/AuthContext';
import { getAxiosError } from '../utils/error';
import toast from 'react-hot-toast';

const STATUS_COLORS = { Available: 'border-l-green-400', Occupied: 'border-l-red-400', Reserved: 'border-l-yellow-400', Cleaning: 'border-l-blue-400' };
const ALL_STATUS = ['Available', 'Occupied', 'Reserved', 'Cleaning'];

export default function TablesPage() {
  const { user } = useAuth();
  const isAdmin = user?.role === 'admin';
  const [tables, setTables] = useState([]);
  const [loading, setLoading] = useState(true);
  const [modal, setModal] = useState(false);
  const [qrModal, setQrModal] = useState(null);
  const [editing, setEditing] = useState(null);
  const [form, setForm] = useState({ tableNumber: '', capacity: 4, location: 'Indoor' });
  const [saving, setSaving] = useState(false);
  const [err, setErr] = useState('');

  const load = async () => { setLoading(true); try { const r = await tableApi.getAll(); setTables(r.data.data.tables); } finally { setLoading(false); } };
  useEffect(() => { load(); }, []);

  const open = t => { setEditing(t || null); setForm(t ? { tableNumber: t.tableNumber, capacity: t.capacity, location: t.location } : { tableNumber: '', capacity: 4, location: 'Indoor' }); setErr(''); setModal(true); };
  const save = async () => {
    if (!form.tableNumber) return setErr('Table number is required.');
    setSaving(true); setErr('');
    try {
      if (editing) await tableApi.update(editing._id, form); else await tableApi.create(form);
      toast.success(editing ? 'Table updated!' : 'Table added!');
      setModal(false); load();
    } catch (e) { setErr(getAxiosError(e)); } finally { setSaving(false); }
  };
  const del = async t => { if (!confirm('Delete this table?')) return; try { await tableApi.delete(t._id); toast.success('Deleted'); load(); } catch (e) { toast.error(getAxiosError(e)); } };
  const updateStatus = async (t, s) => { try { await tableApi.updateStatus(t._id, s); load(); toast.success(`Table ${t.tableNumber}: ${s}`); } catch (e) { toast.error(getAxiosError(e)); } };

  const stats = ALL_STATUS.map(s => ({ status: s, count: tables.filter(t => t.status === s).length }));

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div><h1 className="text-2xl font-display font-bold text-stone-900">Tables</h1><p className="text-stone-500 text-sm">{tables.length} tables total</p></div>
        {isAdmin && <Button size="sm" onClick={() => open()}><Plus className="w-4 h-4" />Add Table</Button>}
      </div>

      {/* Stats row */}
      <div className="grid grid-cols-4 gap-3">
        {stats.map(({ status, count }) => (
          <div key={status} className={`card p-4 border-l-4 ${STATUS_COLORS[status]}`}>
            <p className="text-2xl font-bold text-stone-900">{count}</p>
            <p className="text-xs text-stone-500 mt-0.5">{status}</p>
          </div>
        ))}
      </div>

      {loading ? <div className="flex justify-center py-12"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" /></div> : (
        <div className="grid sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
          {tables.map(t => (
            <div key={t._id} className={`card p-5 border-l-4 ${STATUS_COLORS[t.status] || 'border-l-stone-200'} hover:shadow-md transition-shadow`}>
              <div className="flex items-start justify-between mb-3">
                <div>
                  <p className="text-2xl font-display font-bold text-stone-900">T{t.tableNumber}</p>
                  <p className="text-xs text-stone-400 mt-0.5">{t.capacity} seats · {t.location}</p>
                </div>
                <StatusBadge status={t.status} />
              </div>
              {t.currentOrder && <p className="text-xs text-stone-500 mb-3 bg-stone-50 rounded-lg px-2 py-1">Order: {t.currentOrder.orderNumber}</p>}

              {/* Quick status buttons */}
              <div className="flex flex-wrap gap-1 mb-3">
                {ALL_STATUS.filter(s => s !== t.status).map(s => (
                  <button key={s} onClick={() => updateStatus(t, s)}
                    className="text-xs px-2 py-1 bg-stone-100 hover:bg-stone-200 rounded-lg text-stone-600 transition-colors">{s}</button>
                ))}
              </div>

              {/* Actions */}
              <div className="flex gap-1 border-t border-stone-100 pt-3">
                {t.qrCode && <button onClick={() => setQrModal(t)} className="p-1.5 hover:bg-stone-100 rounded-lg text-stone-400" title="Show QR"><QrCode className="w-3.5 h-3.5" /></button>}
                {isAdmin && <>
                  <button onClick={() => open(t)} className="p-1.5 hover:bg-stone-100 rounded-lg text-stone-400"><Pencil className="w-3.5 h-3.5" /></button>
                  <button onClick={() => del(t)} className="p-1.5 hover:bg-red-50 rounded-lg text-red-400"><Trash2 className="w-3.5 h-3.5" /></button>
                </>}
              </div>
            </div>
          ))}
          {tables.length === 0 && <div className="col-span-full text-center py-16 text-stone-400">No tables added yet.</div>}
        </div>
      )}

      <Modal open={modal} onClose={() => setModal(false)} title={editing ? `Edit Table ${editing.tableNumber}` : 'Add Table'}
        footer={<div className="flex justify-end gap-2"><Button variant="secondary" onClick={() => setModal(false)}>Cancel</Button><Button loading={saving} onClick={save}>{editing ? 'Update' : 'Add Table'}</Button></div>}>
        <div className="space-y-3">
          {err && <Alert message={err} />}
          <div className="grid grid-cols-2 gap-3">
            <Input label="Table Number" type="number" min="1" value={form.tableNumber} onChange={e => setForm({ ...form, tableNumber: e.target.value })} placeholder="e.g. 5" />
            <Input label="Capacity (seats)" type="number" min="1" max="20" value={form.capacity} onChange={e => setForm({ ...form, capacity: e.target.value })} />
          </div>
          <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Location</label>
            <select className="input-field" value={form.location} onChange={e => setForm({ ...form, location: e.target.value })}>
              {['Indoor', 'Outdoor', 'Terrace', 'Private'].map(l => <option key={l}>{l}</option>)}
            </select></div>
          <p className="text-xs text-stone-400">A QR code menu link will be auto-generated for this table.</p>
        </div>
      </Modal>

      {/* QR Code Modal */}
      {qrModal && (
        <Modal open={!!qrModal} onClose={() => setQrModal(null)} title={`QR Code — Table ${qrModal.tableNumber}`}
          footer={<Button variant="secondary" onClick={() => setQrModal(null)}>Close</Button>}>
          <div className="text-center py-4">
            <img src={qrModal.qrCode} alt="QR Code" className="mx-auto w-48 h-48 rounded-xl border border-stone-200" />
            <p className="text-sm text-stone-500 mt-3">Customers can scan this to view the menu</p>
            <p className="text-xs text-stone-400 mt-1">Table {qrModal.tableNumber} · {qrModal.location}</p>
          </div>
        </Modal>
      )}
    </div>
  );
}
EOF
ok "Module 5: Tables done"

# ─────────────────────────────────────────────────────────────
# 6. INVENTORY
# ─────────────────────────────────────────────────────────────
log "Module 6 — Inventory Management..."
cat > "$FE/pages/Inventory.jsx" << 'EOF'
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
EOF
ok "Module 6: Inventory done"

# ─────────────────────────────────────────────────────────────
# 7. ANALYTICS
# ─────────────────────────────────────────────────────────────
log "Module 7 — Analytics Dashboard..."
cat > "$FE/pages/Analytics.jsx" << 'EOF'
import React, { useEffect, useState } from 'react';
import { analyticsApi } from '../api';
import { StatCard } from '../components/ui';
import { formatCurrency } from '../utils/error';
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, PieChart, Pie, Cell, Legend } from 'recharts';
import { TrendingUp, ShoppingBag, DollarSign, Users, Award } from 'lucide-react';

const COLORS = ['#ea580c', '#3b82f6', '#10b981', '#f59e0b', '#8b5cf6', '#ec4899'];

export default function AnalyticsPage() {
  const [summary, setSummary] = useState(null);
  const [daily, setDaily] = useState([]);
  const [topItems, setTopItems] = useState([]);
  const [byCat, setByCat] = useState([]);
  const [byStatus, setByStatus] = useState([]);
  const [loading, setLoading] = useState(true);
  const [days, setDays] = useState(14);

  const load = async () => {
    setLoading(true);
    try {
      const [s, d, t, c, st] = await Promise.all([
        analyticsApi.getSummary(),
        analyticsApi.getDailyRevenue({ days }),
        analyticsApi.getTopItems(),
        analyticsApi.getRevenueByCategory(),
        analyticsApi.getOrdersByStatus(),
      ]);
      setSummary(s.data.data);
      setDaily(d.data.data.daily.map(x => ({ date: x._id.slice(5), revenue: Math.round(x.revenue), orders: x.count })));
      setTopItems(t.data.data.items);
      setByCat(c.data.data.byCategory.map(x => ({ name: x._id, value: Math.round(x.revenue) })));
      setByStatus(st.data.data.byStatus);
    } finally { setLoading(false); }
  };
  useEffect(() => { load(); }, [days]);

  if (loading) return <div className="flex justify-center py-24"><div className="w-10 h-10 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" /></div>;

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div><h1 className="text-2xl font-display font-bold text-stone-900">Analytics</h1><p className="text-stone-500 text-sm">Business performance overview</p></div>
        <select className="input-field w-auto" value={days} onChange={e => setDays(parseInt(e.target.value))}>
          <option value={7}>Last 7 days</option>
          <option value={14}>Last 14 days</option>
          <option value={30}>Last 30 days</option>
        </select>
      </div>

      {/* Summary cards */}
      {summary && (
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
          <StatCard label="Today's Revenue" value={formatCurrency(summary.today?.revenue || 0)} sub={`${summary.today?.orders || 0} orders today`} icon={<DollarSign className="w-5 h-5 text-green-600" />} color="bg-green-50" />
          <StatCard label="Weekly Revenue" value={formatCurrency(summary.week?.revenue || 0)} sub={`${summary.week?.orders || 0} orders`} icon={<TrendingUp className="w-5 h-5 text-blue-600" />} color="bg-blue-50" />
          <StatCard label="Monthly Revenue" value={formatCurrency(summary.month?.revenue || 0)} sub={`${summary.month?.orders || 0} orders`} icon={<ShoppingBag className="w-5 h-5 text-purple-600" />} color="bg-purple-50" />
          <StatCard label="Total Orders" value={summary.totalOrders || 0} sub={`${summary.totalUsers || 0} users`} icon={<Award className="w-5 h-5 text-brand-600" />} color="bg-brand-50" />
        </div>
      )}

      {/* Revenue chart */}
      {daily.length > 0 && (
        <div className="card p-5">
          <h2 className="font-semibold text-stone-900 mb-4 text-sm">Daily Revenue — Last {days} days</h2>
          <ResponsiveContainer width="100%" height={240}>
            <BarChart data={daily} margin={{ top: 4, right: 4, left: 0, bottom: 0 }}>
              <CartesianGrid strokeDasharray="3 3" stroke="#f5f5f4" />
              <XAxis dataKey="date" tick={{ fontSize: 11, fill: '#78716c' }} />
              <YAxis tick={{ fontSize: 11, fill: '#78716c' }} tickFormatter={v => `₹${v >= 1000 ? `${(v / 1000).toFixed(1)}k` : v}`} />
              <Tooltip formatter={v => [formatCurrency(v), 'Revenue']} labelStyle={{ color: '#1c1917' }} />
              <Bar dataKey="revenue" fill="#ea580c" radius={[4, 4, 0, 0]} />
            </BarChart>
          </ResponsiveContainer>
        </div>
      )}

      <div className="grid lg:grid-cols-2 gap-4">
        {/* Top items */}
        {topItems.length > 0 && (
          <div className="card p-5">
            <h2 className="font-semibold text-stone-900 mb-4 text-sm">Top 10 Items by Sales</h2>
            <div className="space-y-3">
              {topItems.map((item, idx) => (
                <div key={item._id} className="flex items-center gap-3">
                  <span className="text-xs font-bold text-stone-300 w-5 flex-shrink-0">#{idx + 1}</span>
                  <div className="flex-1 min-w-0">
                    <div className="flex justify-between text-sm mb-1">
                      <span className="text-stone-900 font-medium truncate">{item.name}</span>
                      <span className="text-stone-500 flex-shrink-0 ml-2">{item.totalQty} sold</span>
                    </div>
                    <div className="h-1.5 bg-stone-100 rounded-full overflow-hidden">
                      <div className="h-full bg-brand-500 rounded-full transition-all" style={{ width: `${(item.totalQty / (topItems[0]?.totalQty || 1)) * 100}%` }} />
                    </div>
                  </div>
                  <span className="text-xs font-semibold text-stone-500 flex-shrink-0">{formatCurrency(item.totalRevenue)}</span>
                </div>
              ))}
            </div>
          </div>
        )}

        {/* Category pie */}
        {byCat.length > 0 && (
          <div className="card p-5">
            <h2 className="font-semibold text-stone-900 mb-4 text-sm">Revenue by Category</h2>
            <ResponsiveContainer width="100%" height={240}>
              <PieChart>
                <Pie data={byCat} dataKey="value" nameKey="name" cx="50%" cy="50%" outerRadius={85} label={({ name, percent }) => `${name} ${(percent * 100).toFixed(0)}%`} labelLine={false}>
                  {byCat.map((_, i) => <Cell key={i} fill={COLORS[i % COLORS.length]} />)}
                </Pie>
                <Tooltip formatter={v => [formatCurrency(v), 'Revenue']} />
              </PieChart>
            </ResponsiveContainer>
          </div>
        )}
      </div>

      {/* Orders by status */}
      {byStatus.length > 0 && (
        <div className="card p-5">
          <h2 className="font-semibold text-stone-900 mb-4 text-sm">All Orders by Status</h2>
          <div className="grid grid-cols-2 sm:grid-cols-5 gap-3">
            {byStatus.map(s => (
              <div key={s._id} className="bg-stone-50 rounded-xl p-4 text-center">
                <p className="text-2xl font-bold text-stone-900">{s.count}</p>
                <p className="text-xs text-stone-500 mt-1">{s._id}</p>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
EOF
ok "Module 7: Analytics done"

# ─────────────────────────────────────────────────────────────
# 8. CUSTOMER MANAGEMENT
# ─────────────────────────────────────────────────────────────
log "Module 8 — Customer Management..."
cat > "$FE/pages/Customers.jsx" << 'EOF'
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
EOF
ok "Module 8: Customers done"

# ─────────────────────────────────────────────────────────────
# 9. USER MANAGEMENT (admin)
# ─────────────────────────────────────────────────────────────
log "Module 9 — User Management..."
cat > "$FE/pages/admin/Users.jsx" << 'EOF'
import React, { useEffect, useState } from 'react';
import { Search, UserX, Shield, Pencil } from 'lucide-react';
import { userApi, authApi } from '../../api';
import { Button, Modal, Input, Alert, RoleBadge } from '../../components/ui';
import { getAxiosError, formatDate } from '../../utils/error';
import toast from 'react-hot-toast';

export default function UsersPage() {
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [role, setRole] = useState('');
  const [createModal, setCreateModal] = useState(false);
  const [form, setForm] = useState({ name: '', email: '', password: '', confirmPassword: '', role: 'staff', phone: '' });
  const [saving, setSaving] = useState(false);
  const [err, setErr] = useState('');

  const load = async () => {
    setLoading(true);
    try { const r = await userApi.getAll({ search, role, limit: 50 }); setUsers(r.data.data.users); }
    finally { setLoading(false); }
  };
  useEffect(() => { const t = setTimeout(load, 300); return () => clearTimeout(t); }, [search, role]);

  const deactivate = async u => {
    if (!confirm(`Deactivate ${u.name}?`)) return;
    try { await userApi.deactivate(u._id); toast.success('User deactivated'); load(); }
    catch (e) { toast.error(getAxiosError(e)); }
  };

  const createStaff = async () => {
    if (!form.name || !form.email || !form.password) return setErr('Name, email and password required.');
    if (form.password !== form.confirmPassword) return setErr('Passwords do not match.');
    setSaving(true); setErr('');
    try {
      await authApi.createStaff(form);
      toast.success(`${form.role} account created!`);
      setCreateModal(false); load();
    } catch (e) { setErr(getAxiosError(e)); } finally { setSaving(false); }
  };

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div><h1 className="text-2xl font-display font-bold text-stone-900">User Management</h1><p className="text-stone-500 text-sm">{users.length} users</p></div>
        <Button size="sm" onClick={() => { setForm({ name: '', email: '', password: '', confirmPassword: '', role: 'staff', phone: '' }); setErr(''); setCreateModal(true); }}>
          <Shield className="w-4 h-4" />Create Staff
        </Button>
      </div>

      <div className="flex gap-3 flex-wrap">
        <div className="relative flex-1 min-w-48"><Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-stone-400" /><input className="input-field pl-9" placeholder="Search users…" value={search} onChange={e => setSearch(e.target.value)} /></div>
        <select className="input-field w-auto" value={role} onChange={e => setRole(e.target.value)}>
          <option value="">All Roles</option>
          <option value="admin">Admin</option>
          <option value="staff">Staff</option>
          <option value="customer">Customer</option>
        </select>
      </div>

      {loading ? <div className="flex justify-center py-12"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" /></div> : (
        <div className="card overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead><tr className="bg-stone-50 border-b border-stone-100">
                {['User', 'Email', 'Role', 'Phone', 'Status', 'Joined', 'Actions'].map(h => (
                  <th key={h} className="text-left px-4 py-3 text-xs font-semibold text-stone-500 uppercase whitespace-nowrap">{h}</th>
                ))}
              </tr></thead>
              <tbody className="divide-y divide-stone-50">
                {users.length === 0
                  ? <tr><td colSpan={7} className="text-center py-12 text-stone-400">No users found</td></tr>
                  : users.map(u => (
                    <tr key={u._id} className="hover:bg-stone-50">
                      <td className="px-4 py-3">
                        <div className="flex items-center gap-2">
                          <div className="w-8 h-8 bg-brand-100 rounded-full flex items-center justify-center text-brand-700 font-bold text-xs">{u.name.charAt(0).toUpperCase()}</div>
                          <span className="font-medium text-stone-900">{u.name}</span>
                        </div>
                      </td>
                      <td className="px-4 py-3 text-stone-500">{u.email}</td>
                      <td className="px-4 py-3"><RoleBadge role={u.role} /></td>
                      <td className="px-4 py-3 text-stone-500">{u.phone || '—'}</td>
                      <td className="px-4 py-3">
                        <span className={`inline-flex items-center gap-1.5 text-xs font-semibold px-2.5 py-1 rounded-full ${u.isActive ? 'bg-green-100 text-green-700' : 'bg-stone-100 text-stone-500'}`}>
                          <span className={`w-1.5 h-1.5 rounded-full ${u.isActive ? 'bg-green-500' : 'bg-stone-400'}`} />
                          {u.isActive ? 'Active' : 'Inactive'}
                        </span>
                      </td>
                      <td className="px-4 py-3 text-stone-400 text-xs">{formatDate(u.createdAt)}</td>
                      <td className="px-4 py-3">
                        {u.isActive && u.role !== 'admin' && (
                          <button onClick={() => deactivate(u)} className="p-1.5 hover:bg-red-50 rounded-lg text-red-400" title="Deactivate"><UserX className="w-3.5 h-3.5" /></button>
                        )}
                      </td>
                    </tr>
                  ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      <Modal open={createModal} onClose={() => setCreateModal(false)} title="Create Staff Account"
        footer={<div className="flex justify-end gap-2"><Button variant="secondary" onClick={() => setCreateModal(false)}>Cancel</Button><Button loading={saving} onClick={createStaff}>Create Account</Button></div>}>
        <div className="space-y-3">
          {err && <Alert message={err} />}
          <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Role</label>
            <div className="grid grid-cols-2 gap-2">
              {['staff', 'admin'].map(r => (
                <button key={r} onClick={() => setForm(f => ({ ...f, role: r }))}
                  className={`py-2.5 rounded-xl text-sm font-medium border transition-all capitalize ${form.role === r ? 'bg-brand-600 text-white border-brand-600' : 'bg-white text-stone-700 border-stone-200'}`}>{r}</button>
              ))}
            </div></div>
          <Input label="Full name" value={form.name} onChange={e => setForm(f => ({ ...f, name: e.target.value }))} placeholder="John Doe" />
          <Input label="Email" type="email" value={form.email} onChange={e => setForm(f => ({ ...f, email: e.target.value }))} placeholder="staff@savoria.com" />
          <Input label="Phone (optional)" value={form.phone} onChange={e => setForm(f => ({ ...f, phone: e.target.value }))} placeholder="+91 98765 43210" />
          <Input label="Password" type="password" value={form.password} onChange={e => setForm(f => ({ ...f, password: e.target.value }))} placeholder="Min 8 chars, uppercase, number, special" />
          <Input label="Confirm password" type="password" value={form.confirmPassword} onChange={e => setForm(f => ({ ...f, confirmPassword: e.target.value }))} placeholder="Repeat password" />
        </div>
      </Modal>
    </div>
  );
}
EOF
ok "Module 9: Users done"

# ─────────────────────────────────────────────────────────────
# 10. CUSTOMER DASHBOARD + MY ORDERS
# ─────────────────────────────────────────────────────────────
log "Module 10 — Customer Dashboard + My Orders..."
cat > "$FE/pages/customer/CustomerDashboard.jsx" << 'EOF'
import React, { useEffect, useState } from 'react';
import { ShoppingBag, Star, UtensilsCrossed, Clock, CheckCircle2 } from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { orderApi } from '../../api';
import { StatusBadge } from '../../components/ui';
import { formatCurrency, formatDate } from '../../utils/error';
import { Link } from 'react-router-dom';

export default function CustomerDashboard() {
  const { user } = useAuth();
  const [orders, setOrders] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    orderApi.getMyOrders().then(r => setOrders(r.data.data.orders)).finally(() => setLoading(false));
  }, []);

  const active = orders.filter(o => ['Pending', 'Preparing', 'Served'].includes(o.status));
  const completed = orders.filter(o => o.status === 'Completed');

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Hero card */}
      <div className="card p-6 bg-gradient-to-r from-brand-600 to-brand-700 border-0">
        <div className="flex items-center justify-between">
          <div>
            <p className="text-orange-200 text-sm font-medium">Welcome back,</p>
            <h1 className="text-2xl font-display font-bold text-white mt-1">{user?.name}</h1>
            <div className="flex items-center gap-3 mt-3 flex-wrap">
              <div className="bg-white/20 rounded-xl px-3 py-1.5">
                <p className="text-orange-100 text-xs">Loyalty Points</p>
                <p className="text-white text-xl font-bold">{user?.loyaltyPoints || 0}</p>
              </div>
              <div className="bg-white/20 rounded-xl px-3 py-1.5">
                <p className="text-orange-100 text-xs">Total Orders</p>
                <p className="text-white text-xl font-bold">{orders.length}</p>
              </div>
              {user?.discountPercent > 0 && (
                <div className="bg-green-500/30 rounded-xl px-3 py-1.5">
                  <p className="text-green-100 text-xs">Your Discount</p>
                  <p className="text-white text-xl font-bold">{user.discountPercent}%</p>
                </div>
              )}
            </div>
          </div>
          <div className="w-20 h-20 bg-white/10 rounded-2xl flex items-center justify-center flex-shrink-0">
            <UtensilsCrossed className="w-10 h-10 text-white/60" />
          </div>
        </div>
      </div>

      {/* Quick actions */}
      <div className="grid grid-cols-2 gap-3">
        <Link to="/menu" className="card p-4 flex items-center gap-3 hover:shadow-md transition-shadow cursor-pointer">
          <div className="w-10 h-10 bg-brand-50 rounded-xl flex items-center justify-center flex-shrink-0"><UtensilsCrossed className="w-5 h-5 text-brand-600" /></div>
          <div><p className="font-semibold text-stone-900 text-sm">Browse Menu</p><p className="text-xs text-stone-400">See all dishes</p></div>
        </Link>
        <Link to="/my-orders" className="card p-4 flex items-center gap-3 hover:shadow-md transition-shadow cursor-pointer">
          <div className="w-10 h-10 bg-purple-50 rounded-xl flex items-center justify-center flex-shrink-0"><ShoppingBag className="w-5 h-5 text-purple-600" /></div>
          <div><p className="font-semibold text-stone-900 text-sm">Place Order</p><p className="text-xs text-stone-400">Order food now</p></div>
        </Link>
      </div>

      {/* Active orders */}
      {active.length > 0 && (
        <div>
          <h2 className="text-sm font-semibold text-stone-900 mb-3 flex items-center gap-2"><Clock className="w-4 h-4 text-brand-500" />Active Orders</h2>
          <div className="space-y-2">
            {active.map(o => (
              <div key={o._id} className="card p-4 border-l-4 border-l-brand-400">
                <div className="flex justify-between items-start">
                  <div><p className="font-semibold text-stone-900 text-sm">{o.orderNumber}</p><p className="text-xs text-stone-400 mt-0.5">{o.items.map(i => i.name).join(', ')}</p></div>
                  <div className="text-right"><StatusBadge status={o.status} /><p className="font-bold text-stone-900 text-sm mt-1">{formatCurrency(o.total)}</p></div>
                </div>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Recent completed */}
      {completed.length > 0 && (
        <div className="card overflow-hidden">
          <div className="px-5 py-4 border-b border-stone-100 flex items-center gap-2">
            <CheckCircle2 className="w-4 h-4 text-green-500" />
            <h2 className="text-sm font-semibold text-stone-900">Order History</h2>
          </div>
          <div className="divide-y divide-stone-50">
            {completed.slice(0, 5).map(o => (
              <div key={o._id} className="flex justify-between items-center px-5 py-3">
                <div><p className="text-sm font-medium text-stone-900">{o.orderNumber}</p><p className="text-xs text-stone-400">{formatDate(o.createdAt)} · {o.items.length} item(s)</p></div>
                <div className="text-right"><p className="font-semibold text-stone-900 text-sm">{formatCurrency(o.total)}</p><StatusBadge status={o.status} /></div>
              </div>
            ))}
          </div>
        </div>
      )}

      {orders.length === 0 && !loading && (
        <div className="card p-10 text-center">
          <div className="text-5xl mb-3">🍽</div>
          <p className="text-stone-600 font-medium">No orders yet</p>
          <p className="text-stone-400 text-sm mt-1">Browse the menu and place your first order!</p>
          <Link to="/my-orders" className="btn-primary mt-4 inline-flex">Order Now</Link>
        </div>
      )}
    </div>
  );
}
EOF
ok "Module 10: Customer Dashboard done"

cat > "$FE/pages/customer/MyOrders.jsx" << 'EOF'
import React, { useEffect, useState } from 'react';
import { X, Plus } from 'lucide-react';
import { orderApi, menuApi, tableApi } from '../../api';
import { Button, Modal, Alert, StatusBadge } from '../../components/ui';
import { getAxiosError, formatCurrency, formatDateTime } from '../../utils/error';
import toast from 'react-hot-toast';

const CATS = ['Starters', 'Main Course', 'Drinks', 'Desserts'];

export default function MyOrdersPage() {
  const [orders, setOrders] = useState([]);
  const [loading, setLoading] = useState(true);
  const [createModal, setCreateModal] = useState(false);
  const [menuItems, setMenuItems] = useState([]);
  const [tables, setTables] = useState([]);
  const [cart, setCart] = useState([]);
  const [tableId, setTableId] = useState('');
  const [orderType, setOrderType] = useState('Dine-in');
  const [menuCat, setMenuCat] = useState('');
  const [creating, setCreating] = useState(false);
  const [err, setErr] = useState('');

  const load = async () => { setLoading(true); try { const r = await orderApi.getMyOrders(); setOrders(r.data.data.orders); } finally { setLoading(false); } };
  useEffect(() => { load(); }, []);

  const openCreate = async () => {
    const [m, t] = await Promise.all([menuApi.getAll({ available: true }), tableApi.getAll()]);
    setMenuItems(m.data.data.items); setTables(t.data.data.tables.filter(x => x.status === 'Available'));
    setCart([]); setTableId(''); setOrderType('Dine-in'); setMenuCat(''); setErr(''); setCreateModal(true);
  };

  const addToCart = item => setCart(prev => { const ex = prev.find(c => c.menuItemId === item._id); return ex ? prev.map(c => c.menuItemId === item._id ? { ...c, quantity: c.quantity + 1 } : c) : [...prev, { menuItemId: item._id, name: item.name, price: item.price, quantity: 1 }]; });
  const changeQty = (id, delta) => setCart(prev => prev.map(c => c.menuItemId === id ? { ...c, quantity: Math.max(0, c.quantity + delta) } : c).filter(c => c.quantity > 0));
  const removeItem = id => setCart(prev => prev.filter(c => c.menuItemId !== id));

  const placeOrder = async () => {
    if (!cart.length) return setErr('Add at least one item.');
    setCreating(true); setErr('');
    try { await orderApi.create({ tableId: tableId || undefined, items: cart, orderType }); toast.success('Order placed!'); setCreateModal(false); load(); }
    catch (e) { setErr(getAxiosError(e)); } finally { setCreating(false); }
  };

  const cancel = async id => { if (!confirm('Cancel this order?')) return; try { await orderApi.cancel(id); toast.success('Order cancelled'); load(); } catch (e) { toast.error(getAxiosError(e)); } };

  const cartTotal = cart.reduce((s, i) => s + i.price * i.quantity, 0);
  const filteredMenu = menuCat ? menuItems.filter(m => m.category === menuCat) : menuItems;

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div><h1 className="text-2xl font-display font-bold text-stone-900">My Orders</h1><p className="text-stone-500 text-sm">{orders.length} orders</p></div>
        <Button size="sm" onClick={openCreate}><Plus className="w-4 h-4" />Place Order</Button>
      </div>

      {loading ? <div className="flex justify-center py-12"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" /></div>
        : orders.length === 0 ? <div className="card p-12 text-center"><div className="text-5xl mb-3">🛒</div><p className="text-stone-500">No orders yet</p><p className="text-stone-400 text-sm mt-1">Tap "Place Order" to get started</p></div>
        : <div className="space-y-3">{orders.map(o => (
          <div key={o._id} className="card p-5">
            <div className="flex items-start justify-between mb-2">
              <div><p className="font-semibold text-stone-900">{o.orderNumber}</p><p className="text-xs text-stone-400 mt-0.5">{formatDateTime(o.createdAt)} · {o.orderType}</p></div>
              <StatusBadge status={o.status} />
            </div>
            <p className="text-sm text-stone-500 mb-3 line-clamp-1">{o.items.map(i => `${i.name} ×${i.quantity}`).join(' · ')}</p>
            <div className="flex items-center justify-between border-t border-stone-100 pt-3">
              <p className="font-bold text-stone-900">{formatCurrency(o.total)}</p>
              {o.status === 'Pending' && <Button variant="danger" size="sm" onClick={() => cancel(o._id)}>Cancel</Button>}
            </div>
          </div>
        ))}</div>}

      <Modal open={createModal} onClose={() => setCreateModal(false)} title="Place Order"
        footer={
          <div className="flex items-center justify-between">
            <span className="text-sm font-semibold text-stone-700">{cart.length > 0 ? `${formatCurrency(cartTotal * 1.18)} total (incl. 18% GST)` : 'No items added'}</span>
            <div className="flex gap-2"><Button variant="secondary" onClick={() => setCreateModal(false)}>Cancel</Button><Button loading={creating} onClick={placeOrder} disabled={cart.length === 0}>Place Order {cart.length > 0 && `(${cart.length})`}</Button></div>
          </div>
        }>
        <div className="space-y-4">
          {err && <Alert message={err} />}
          <div className="grid grid-cols-2 gap-3">
            <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Order type</label>
              <select className="input-field" value={orderType} onChange={e => setOrderType(e.target.value)}>{['Dine-in', 'Takeaway', 'Delivery'].map(t => <option key={t}>{t}</option>)}</select></div>
            <div><label className="block text-sm font-medium text-stone-700 mb-1.5">Table</label>
              <select className="input-field" value={tableId} onChange={e => setTableId(e.target.value)}><option value="">No table</option>{tables.map(t => <option key={t._id} value={t._id}>Table {t.tableNumber}</option>)}</select></div>
          </div>
          <div>
            <div className="flex gap-2 flex-wrap mb-2">{['All', ...CATS].map(c => (<button key={c} onClick={() => setMenuCat(c === 'All' ? '' : c)} className={`px-2.5 py-1 rounded-lg text-xs font-medium ${(c === 'All' ? !menuCat : menuCat === c) ? 'bg-brand-600 text-white' : 'bg-stone-100 text-stone-600 hover:bg-stone-200'}`}>{c}</button>))}</div>
            <div className="border border-stone-200 rounded-xl overflow-hidden"><div className="overflow-y-auto" style={{ maxHeight: '180px' }}>
              {filteredMenu.map(m => (<button key={m._id} onClick={() => addToCart(m)} className="flex items-center justify-between w-full px-4 py-2.5 hover:bg-brand-50 text-left border-b border-stone-50 last:border-0 transition-colors">
                <span className="text-sm text-stone-900">{m.name}</span>
                <span className="text-sm font-semibold text-brand-600 ml-2 flex-shrink-0">{formatCurrency(m.price)}</span>
              </button>))}
            </div></div>
          </div>
          {cart.length > 0 && <div>
            <div className="border border-stone-200 rounded-xl overflow-hidden"><div className="overflow-y-auto" style={{ maxHeight: '150px' }}>
              {cart.map(c => (<div key={c.menuItemId} className="flex items-center gap-2 px-4 py-2.5 border-b border-stone-50 last:border-0">
                <span className="text-sm flex-1 truncate">{c.name}</span>
                <button onClick={() => changeQty(c.menuItemId, -1)} className="w-6 h-6 rounded bg-stone-100 hover:bg-stone-200 font-bold text-sm flex items-center justify-center">−</button>
                <span className="w-6 text-center text-sm font-semibold">{c.quantity}</span>
                <button onClick={() => changeQty(c.menuItemId, 1)} className="w-6 h-6 rounded bg-stone-100 hover:bg-stone-200 font-bold text-sm flex items-center justify-center">+</button>
                <span className="text-sm font-semibold w-20 text-right flex-shrink-0">{formatCurrency(c.price * c.quantity)}</span>
                <button onClick={() => removeItem(c.menuItemId)} className="text-red-400 hover:text-red-600"><X className="w-3.5 h-3.5" /></button>
              </div>))}
            </div>
            <div className="bg-brand-50 border-t border-brand-100 px-4 py-2.5 flex justify-between"><span className="text-sm font-bold">Total (incl. 18% GST)</span><span className="text-sm font-bold text-brand-700">{formatCurrency(cartTotal * 1.18)}</span></div>
            </div>
          </div>}
        </div>
      </Modal>
    </div>
  );
}
EOF
ok "Module 10-11: My Orders done"

# ─────────────────────────────────────────────────────────────
# UPDATE API INDEX — add createStaff
# ─────────────────────────────────────────────────────────────
log "Updating API index..."
cat > "$FE/api/index.js" << 'EOF'
import api from './client';
export const authApi   = {
  signup: d => api.post('/auth/signup', d),
  login:  d => api.post('/auth/login',  d),
  logout: () => api.post('/auth/logout'),
  getMe:  () => api.get('/auth/me'),
  changePassword: d => api.patch('/auth/change-password', d),
  createStaff: d => api.post('/auth/admin/create-staff', d),
};
export const userApi      = { getAll: p => api.get('/users', { params: p }), getById: id => api.get(`/users/${id}`), update: (id, d) => api.patch(`/users/${id}`, d), deactivate: id => api.delete(`/users/${id}`), getStats: () => api.get('/users/stats') };
export const menuApi      = { getAll: p => api.get('/menu', { params: p }), getById: id => api.get(`/menu/${id}`), create: d => api.post('/menu', d, { headers: { 'Content-Type': 'multipart/form-data' } }), update: (id, d) => api.put(`/menu/${id}`, d, { headers: { 'Content-Type': 'multipart/form-data' } }), delete: id => api.delete(`/menu/${id}`), toggle: id => api.patch(`/menu/${id}/toggle`) };
export const tableApi     = { getAll: p => api.get('/tables', { params: p }), create: d => api.post('/tables', d), update: (id, d) => api.put(`/tables/${id}`, d), delete: id => api.delete(`/tables/${id}`), updateStatus: (id, s) => api.patch(`/tables/${id}/status`, { status: s }) };
export const orderApi     = { getAll: p => api.get('/orders', { params: p }), getById: id => api.get(`/orders/${id}`), create: d => api.post('/orders', d), updateStatus: (id, s) => api.patch(`/orders/${id}/status`, { status: s }), addItems: (id, d) => api.post(`/orders/${id}/items`, d), cancel: id => api.patch(`/orders/${id}/cancel`), getMyOrders: () => api.get('/orders/my') };
export const billingApi   = { getAll: p => api.get('/billing', { params: p }), getById: id => api.get(`/billing/${id}`), generate: d => api.post('/billing/generate', d), downloadPDF: id => api.get(`/billing/${id}/pdf`, { responseType: 'blob' }) };
export const inventoryApi = { getAll: p => api.get('/inventory', { params: p }), getLowStock: () => api.get('/inventory/low-stock'), create: d => api.post('/inventory', d), update: (id, d) => api.put(`/inventory/${id}`, d), delete: id => api.delete(`/inventory/${id}`), restock: (id, q) => api.patch(`/inventory/${id}/restock`, { quantity: q }) };
export const analyticsApi = { getSummary: () => api.get('/analytics/summary'), getDailyRevenue: p => api.get('/analytics/daily-revenue', { params: p }), getTopItems: () => api.get('/analytics/top-items'), getOrdersByStatus: () => api.get('/analytics/orders-by-status'), getRevenueByCategory: () => api.get('/analytics/revenue-by-category') };
export const customerApi  = { getAll: p => api.get('/customers', { params: p }), getById: id => api.get(`/customers/${id}`), updateLoyalty: (id, d) => api.patch(`/customers/${id}/loyalty`, d), applyDiscount: (id, d) => api.patch(`/customers/${id}/discount`, d) };
EOF
ok "API index updated"

# ─────────────────────────────────────────────────────────────
# FULL APP.JSX ROUTING
# ─────────────────────────────────────────────────────────────
log "Updating App.jsx with all routes..."
cat > "$FE/App.jsx" << 'EOF'
import React, { lazy, Suspense } from 'react';
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { Toaster } from 'react-hot-toast';
import { AuthProvider, useAuth } from './context/AuthContext';
import { ProtectedRoute, PublicOnlyRoute } from './components/auth/ProtectedRoute';
import AppLayout from './components/layout/AppLayout';
import Login  from './pages/Login';
import Signup from './pages/Signup';

// Lazy load all pages
const AdminDashboard    = lazy(() => import('./pages/admin/AdminDashboard'));
const StaffDashboard    = lazy(() => import('./pages/staff/StaffDashboard'));
const CustomerDashboard = lazy(() => import('./pages/customer/CustomerDashboard'));
const MenuPage          = lazy(() => import('./pages/Menu'));
const OrdersPage        = lazy(() => import('./pages/Orders'));
const MyOrdersPage      = lazy(() => import('./pages/customer/MyOrders'));
const BillingPage       = lazy(() => import('./pages/Billing'));
const TablesPage        = lazy(() => import('./pages/Tables'));
const InventoryPage     = lazy(() => import('./pages/Inventory'));
const AnalyticsPage     = lazy(() => import('./pages/Analytics'));
const CustomersPage     = lazy(() => import('./pages/Customers'));
const UsersPage         = lazy(() => import('./pages/admin/Users'));

const Spinner = () => (
  <div className="min-h-screen flex items-center justify-center bg-stone-50">
    <div className="w-10 h-10 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" />
  </div>
);

const ROLE_HOME = { admin: '/admin', staff: '/staff', customer: '/customer' };

const RootRedirect = () => {
  const { isAuthenticated, isLoading, user } = useAuth();
  if (isLoading) return <Spinner />;
  if (!isAuthenticated) return <Navigate to="/login" replace />;
  return <Navigate to={ROLE_HOME[user?.role] || '/login'} replace />;
};

// Wrap a page in ProtectedRoute + AppLayout
const Page = (Component, roles) => (
  <ProtectedRoute allowedRoles={roles}>
    <AppLayout><Component /></AppLayout>
  </ProtectedRoute>
);

export default function App() {
  return (
    <BrowserRouter>
      <AuthProvider>
        <Toaster position="top-right" toastOptions={{
          style: { borderRadius: '12px', fontFamily: 'Plus Jakarta Sans, sans-serif', fontSize: '14px' },
          success: { iconTheme: { primary: '#16a34a', secondary: '#fff' } },
          error:   { iconTheme: { primary: '#dc2626', secondary: '#fff' } },
        }} />
        <Suspense fallback={<Spinner />}>
          <Routes>
            {/* Public routes */}
            <Route path="/login"  element={<PublicOnlyRoute><Login /></PublicOnlyRoute>} />
            <Route path="/signup" element={<PublicOnlyRoute><Signup /></PublicOnlyRoute>} />
            <Route path="/"       element={<RootRedirect />} />

            {/* Admin routes */}
            <Route path="/admin"     element={Page(AdminDashboard, ['admin'])} />
            <Route path="/inventory" element={Page(InventoryPage,  ['admin'])} />
            <Route path="/analytics" element={Page(AnalyticsPage,  ['admin'])} />
            <Route path="/customers" element={Page(CustomersPage,  ['admin'])} />
            <Route path="/users"     element={Page(UsersPage,      ['admin'])} />

            {/* Staff routes */}
            <Route path="/staff"   element={Page(StaffDashboard, ['staff'])} />

            {/* Shared admin+staff */}
            <Route path="/orders"  element={Page(OrdersPage,  ['admin', 'staff'])} />
            <Route path="/billing" element={Page(BillingPage, ['admin', 'staff'])} />
            <Route path="/tables"  element={Page(TablesPage,  ['admin', 'staff'])} />

            {/* All authenticated users */}
            <Route path="/menu" element={Page(MenuPage, ['admin', 'staff', 'customer'])} />

            {/* Customer routes */}
            <Route path="/customer"  element={Page(CustomerDashboard, ['customer'])} />
            <Route path="/my-orders" element={Page(MyOrdersPage,      ['customer'])} />

            {/* 404 */}
            <Route path="*" element={
              <div className="min-h-screen flex flex-col items-center justify-center bg-stone-50 text-center">
                <p className="text-8xl font-display font-bold text-stone-200">404</p>
                <p className="text-stone-500 mt-2 mb-6">Page not found</p>
                <a href="/" className="btn-primary">Go home</a>
              </div>
            } />
          </Routes>
        </Suspense>
      </AuthProvider>
    </BrowserRouter>
  );
}
EOF
ok "App.jsx updated with all routes"

# ─────────────────────────────────────────────────────────────
# UPDATE SIDEBAR NAV
# ─────────────────────────────────────────────────────────────
log "Updating sidebar navigation..."
cat > "$FE/components/layout/AppLayout.jsx" << 'EOF'
import React, { useState } from 'react';
import { NavLink, useNavigate } from 'react-router-dom';
import { ChefHat, LayoutDashboard, UtensilsCrossed, ShoppingBag, Receipt, Table2, Package, BarChart3, Users, Shield, LogOut, Menu, X, Bell, ChevronDown, ShoppingCart, Star } from 'lucide-react';
import { clsx } from 'clsx';
import { useAuth } from '../../context/AuthContext';
import { RoleBadge } from '../ui';
import toast from 'react-hot-toast';

const NAV = [
  { label: 'Dashboard',   icon: <LayoutDashboard className="w-4 h-4" />, to: '/admin',     roles: ['admin'] },
  { label: 'Dashboard',   icon: <LayoutDashboard className="w-4 h-4" />, to: '/staff',     roles: ['staff'] },
  { label: 'Home',        icon: <LayoutDashboard className="w-4 h-4" />, to: '/customer',  roles: ['customer'] },
  { label: 'Menu',        icon: <UtensilsCrossed className="w-4 h-4" />, to: '/menu',      roles: ['admin', 'staff', 'customer'] },
  { label: 'Orders',      icon: <ShoppingBag    className="w-4 h-4" />, to: '/orders',    roles: ['admin', 'staff'] },
  { label: 'My Orders',   icon: <ShoppingCart   className="w-4 h-4" />, to: '/my-orders', roles: ['customer'] },
  { label: 'Billing',     icon: <Receipt        className="w-4 h-4" />, to: '/billing',   roles: ['admin', 'staff'] },
  { label: 'Tables',      icon: <Table2         className="w-4 h-4" />, to: '/tables',    roles: ['admin', 'staff'] },
  { label: 'Inventory',   icon: <Package        className="w-4 h-4" />, to: '/inventory', roles: ['admin'] },
  { label: 'Analytics',   icon: <BarChart3      className="w-4 h-4" />, to: '/analytics', roles: ['admin'] },
  { label: 'Customers',   icon: <Users          className="w-4 h-4" />, to: '/customers', roles: ['admin'] },
  { label: 'Users',       icon: <Shield         className="w-4 h-4" />, to: '/users',     roles: ['admin'] },
];

export default function AppLayout({ children }) {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const [sidebarOpen, setSidebarOpen] = useState(false);

  const nav = NAV.filter(n => user && n.roles.includes(user.role));
  const handleLogout = async () => { await logout(); toast.success('Logged out'); navigate('/login'); };

  const SidebarContent = () => (
    <div className="flex flex-col h-full">
      <div className="flex items-center gap-3 px-5 py-5 border-b border-stone-100">
        <div className="w-9 h-9 bg-brand-600 rounded-xl flex items-center justify-center flex-shrink-0"><ChefHat className="w-5 h-5 text-white" /></div>
        <div><p className="font-display font-bold text-stone-900 text-base leading-none">Savoria</p><p className="text-stone-400 text-xs mt-0.5">Restaurant OS</p></div>
      </div>

      <nav className="flex-1 px-3 py-4 space-y-0.5 overflow-y-auto">
        {nav.map(item => (
          <NavLink key={item.to} to={item.to} end onClick={() => setSidebarOpen(false)}
            className={({ isActive }) => clsx('flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium transition-all duration-150',
              isActive ? 'bg-brand-50 text-brand-700 font-semibold' : 'text-stone-600 hover:bg-stone-50 hover:text-stone-900')}>
            {item.icon}
            {item.label}
          </NavLink>
        ))}
      </nav>

      <div className="px-3 pb-4 border-t border-stone-100 pt-3 space-y-0.5">
        <button onClick={handleLogout} className="flex items-center gap-3 px-3 py-2.5 w-full rounded-xl text-sm font-medium text-red-500 hover:bg-red-50 transition-all">
          <LogOut className="w-4 h-4" />Sign out
        </button>
        <div className="flex items-center gap-3 px-3 py-2.5 mt-1">
          <div className="w-8 h-8 bg-brand-100 rounded-full flex items-center justify-center text-brand-700 font-bold text-xs flex-shrink-0">{user?.name.charAt(0).toUpperCase()}</div>
          <div className="min-w-0 flex-1">
            <p className="text-sm font-semibold text-stone-900 truncate">{user?.name}</p>
            <p className="text-xs text-stone-400 truncate">{user?.email}</p>
          </div>
        </div>
      </div>
    </div>
  );

  return (
    <div className="flex h-screen bg-stone-50 overflow-hidden">
      <aside className="hidden lg:flex w-60 flex-col bg-white border-r border-stone-100 flex-shrink-0"><SidebarContent /></aside>

      {sidebarOpen && (
        <div className="lg:hidden fixed inset-0 z-50 flex">
          <div className="fixed inset-0 bg-black/30" onClick={() => setSidebarOpen(false)} />
          <aside className="relative w-64 bg-white flex flex-col shadow-xl">
            <button onClick={() => setSidebarOpen(false)} className="absolute top-4 right-4 text-stone-400 hover:text-stone-600"><X className="w-5 h-5" /></button>
            <SidebarContent />
          </aside>
        </div>
      )}

      <div className="flex-1 flex flex-col overflow-hidden">
        <header className="bg-white border-b border-stone-100 px-4 lg:px-6 py-3 flex items-center justify-between flex-shrink-0">
          <button className="lg:hidden text-stone-500 hover:text-stone-800" onClick={() => setSidebarOpen(true)}><Menu className="w-5 h-5" /></button>
          <div className="flex items-center gap-3 ml-auto">
            <button className="relative w-9 h-9 rounded-xl bg-stone-50 hover:bg-stone-100 flex items-center justify-center transition-colors">
              <Bell className="w-4 h-4 text-stone-600" />
              <span className="absolute top-1.5 right-1.5 w-2 h-2 bg-red-500 rounded-full" />
            </button>
            <div className="flex items-center gap-2 bg-stone-50 rounded-xl px-3 py-2 cursor-pointer hover:bg-stone-100 transition-colors">
              <div className="w-7 h-7 bg-brand-100 rounded-full flex items-center justify-center text-brand-700 font-bold text-xs">{user?.name.charAt(0).toUpperCase()}</div>
              <div className="hidden sm:block"><p className="text-xs font-semibold text-stone-900">{user?.name}</p></div>
              {user && <RoleBadge role={user.role} />}
              <ChevronDown className="w-3 h-3 text-stone-400" />
            </div>
          </div>
        </header>
        <main className="flex-1 overflow-y-auto p-4 lg:p-6">{children}</main>
      </div>
    </div>
  );
}
EOF
ok "Sidebar updated"

# ─────────────────────────────────────────────────────────────
# SUMMARY
# ─────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║  ✅  All 12 Modules Added Successfully                   ║${NC}"
echo -e "${BOLD}╠══════════════════════════════════════════════════════════╣${NC}"
echo -e "║  1. Auth         — JWT, RBAC, bcrypt, account locking   ║"
echo -e "║  2. Menu         — CRUD, image upload, category filter   ║"
echo -e "║  3. Orders       — Create, cart fixed, status pipeline   ║"
echo -e "║  4. Billing      — Auto bill, GST, PDF download          ║"
echo -e "║  5. Tables       — Dashboard, QR codes, status mgmt     ║"
echo -e "║  6. Inventory    — Stock, low-stock alerts, restock      ║"
echo -e "║  7. Analytics    — Charts, revenue, top items, pie       ║"
echo -e "║  8. Customers    — History, loyalty points, discounts    ║"
echo -e "║  9. Users        — Create staff, deactivate, search      ║"
echo -e "║  10. Dashboards  — Admin, Staff, Customer all updated    ║"
echo -e "║  11. My Orders   — Customer order + place order fixed    ║"
echo -e "║  12. Advanced    — QR codes on tables, loyalty system    ║"
echo -e "${BOLD}╠══════════════════════════════════════════════════════════╣${NC}"
echo -e "║  🌐 App  → ${CYAN}http://localhost:5175${NC}                        ║"
echo -e "║  🔌 API  → ${CYAN}http://localhost:5000${NC}                        ║"
echo -e "${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${CYAN}Vite will hot-reload. No restart needed.${NC}"
echo ""
