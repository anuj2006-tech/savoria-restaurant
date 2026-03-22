import React, { useEffect, useState } from 'react';
import { ShoppingBag, Table2, CheckCircle2 } from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { orderApi, tableApi } from '../../api';
import { StatCard, StatusBadge } from '../../components/ui';
import { formatCurrency, formatDateTime } from '../../utils/error';

export default function StaffDashboard() {
  const { user } = useAuth();
  const [orders, setOrders]   = useState([]);
  const [tables, setTables]   = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    Promise.all([orderApi.getAll({ limit: 10 }), tableApi.getAll()])
      .then(([o, t]) => { setOrders(o.data.data.orders.filter(x => ['Pending','Preparing'].includes(x.status))); setTables(t.data.data.tables); })
      .finally(() => setLoading(false));
  }, []);

  const occupied  = tables.filter(t => t.status === 'Occupied').length;
  const available = tables.filter(t => t.status === 'Available').length;

  return (
    <div className="space-y-6 animate-fade-in">
      <div>
        <h1 className="text-2xl font-display font-bold text-stone-900">Hey {user?.name.split(' ')[0]}! 👋</h1>
        <p className="text-stone-500 text-sm">Your DineFlow shift overview.</p>
      </div>

      <div className="grid grid-cols-3 gap-4">
        <StatCard label="Active orders"   value={loading?'…':orders.length} icon={<ShoppingBag className="w-5 h-5 text-orange-600"/>} color="bg-orange-50"/>
        <StatCard label="Tables occupied" value={loading?'…':occupied}      sub={`of ${tables.length}`} icon={<Table2 className="w-5 h-5 text-blue-600"/>} color="bg-blue-50"/>
        <StatCard label="Tables free"     value={loading?'…':available}     icon={<CheckCircle2 className="w-5 h-5 text-green-600"/>} color="bg-green-50"/>
      </div>

      <div className="card overflow-hidden">
        <div className="px-5 py-4 border-b border-stone-100">
          <h2 className="font-semibold text-stone-900 text-sm">Active orders</h2>
        </div>
        {loading
          ? <div className="p-8 flex justify-center"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin"/></div>
          : orders.length === 0
            ? <div className="p-8 text-center text-stone-400 text-sm">No active orders right now</div>
            : (
              <div className="divide-y divide-stone-50">
                {orders.map(o => (
                  <div key={o._id} className="flex items-center justify-between px-5 py-3">
                    <div>
                      <p className="text-sm font-semibold text-stone-900">{o.orderNumber}</p>
                      <p className="text-xs text-stone-400">{formatDateTime(o.createdAt)} · Table {o.table?.tableNumber || '—'}</p>
                    </div>
                    <div className="flex items-center gap-3">
                      <StatusBadge status={o.status}/>
                      <p className="text-sm font-semibold text-stone-900">{formatCurrency(o.total)}</p>
                    </div>
                  </div>
                ))}
              </div>
            )
        }
      </div>
    </div>
  );
}
