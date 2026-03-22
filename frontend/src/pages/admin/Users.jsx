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
