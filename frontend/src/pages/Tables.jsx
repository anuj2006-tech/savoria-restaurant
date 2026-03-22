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
