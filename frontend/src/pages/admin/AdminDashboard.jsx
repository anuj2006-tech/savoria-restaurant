import React, { useEffect, useState } from 'react';
import { Users, ShoppingBag, TrendingUp, DollarSign, Package } from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { userApi, analyticsApi, inventoryApi } from '../../api';
import { StatCard, RoleBadge } from '../../components/ui';
import { formatCurrency, formatDate } from '../../utils/error';
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts';

export default function AdminDashboard() {
  const { user } = useAuth();
  const [stats, setStats]     = useState({});
  const [users, setUsers]     = useState([]);
  const [revenue, setRevenue] = useState([]);
  const [lowStock, setLowStock] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    Promise.all([
      userApi.getStats(),
      userApi.getAll({ limit: 6 }),
      analyticsApi.getSummary(),
      analyticsApi.getDailyRevenue({ days: 14 }),
      inventoryApi.getLowStock(),
    ]).then(([s, u, a, dr, ls]) => {
      setStats({ users: s.data.data.stats, analytics: a.data.data });
      setUsers(u.data.data.users);
      setRevenue(dr.data.data.daily.map(d => ({ date: d._id.slice(5), revenue: d.revenue, orders: d.count })));
      setLowStock(ls.data.data.items.slice(0, 3));
    }).finally(() => setLoading(false));
  }, []);

  const an = stats.analytics;

  return (
    <div className="space-y-6 animate-fade-in">
      <div>
        <h1 className="text-2xl font-display font-bold text-stone-900">
          Good morning, {user?.name.split(' ')[0]} 👋
        </h1>
        <p className="text-stone-500 text-sm mt-0.5">Here's DineFlow at a glance.</p>
      </div>

      {/* KPI cards */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard label="Today's Revenue"   value={loading?'…':formatCurrency(an?.today?.revenue||0)}  sub={`${an?.today?.orders||0} orders today`}  icon={<DollarSign className="w-5 h-5 text-green-600"/>}  color="bg-green-50"/>
        <StatCard label="Monthly Revenue"   value={loading?'…':formatCurrency(an?.month?.revenue||0)}  sub={`${an?.month?.orders||0} orders`}          icon={<TrendingUp className="w-5 h-5 text-blue-600"/>}   color="bg-blue-50"/>
        <StatCard label="Total Users"       value={loading?'…':(stats.users?.admin?.total||0)+(stats.users?.staff?.total||0)+(stats.users?.customer?.total||0)} sub={`${stats.users?.staff?.total||0} staff`} icon={<Users className="w-5 h-5 text-purple-600"/>} color="bg-purple-50"/>
        <StatCard label="Low Stock Alerts"  value={loading?'…':lowStock.length}                        sub="Items need restock"                         icon={<Package className="w-5 h-5 text-red-600"/>}      color="bg-red-50"/>
      </div>

      {/* Revenue chart */}
      {revenue.length > 0 && (
        <div className="card p-5">
          <h2 className="font-semibold text-stone-900 mb-4 text-sm">Revenue — last 14 days</h2>
          <ResponsiveContainer width="100%" height={200}>
            <BarChart data={revenue}>
              <CartesianGrid strokeDasharray="3 3" stroke="#f5f5f4"/>
              <XAxis dataKey="date" tick={{ fontSize: 11 }}/>
              <YAxis tick={{ fontSize: 11 }}/>
              <Tooltip formatter={v => [formatCurrency(v), 'Revenue']}/>
              <Bar dataKey="revenue" fill="#ea580c" radius={[4,4,0,0]}/>
            </BarChart>
          </ResponsiveContainer>
        </div>
      )}

      <div className="grid lg:grid-cols-2 gap-4">
        {/* Recent users */}
        <div className="card overflow-hidden">
          <div className="px-5 py-4 border-b border-stone-100">
            <h2 className="font-semibold text-stone-900 text-sm">Recent users</h2>
          </div>
          <div className="divide-y divide-stone-50">
            {users.map(u => (
              <div key={u._id} className="flex items-center gap-3 px-5 py-3">
                <div className="w-8 h-8 bg-brand-100 rounded-full flex items-center justify-center text-brand-700 font-bold text-xs flex-shrink-0">
                  {u.name.charAt(0).toUpperCase()}
                </div>
                <div className="flex-1 min-w-0">
                  <p className="text-sm font-medium text-stone-900 truncate">{u.name}</p>
                  <p className="text-xs text-stone-400 truncate">{u.email}</p>
                </div>
                <RoleBadge role={u.role}/>
              </div>
            ))}
          </div>
        </div>

        {/* Low stock */}
        {lowStock.length > 0 && (
          <div className="card overflow-hidden">
            <div className="px-5 py-4 border-b border-stone-100">
              <h2 className="font-semibold text-stone-900 text-sm">⚠ Low stock alerts</h2>
            </div>
            <div className="divide-y divide-stone-50">
              {lowStock.map(i => (
                <div key={i._id} className="flex items-center justify-between px-5 py-3">
                  <div>
                    <p className="text-sm font-medium text-stone-900">{i.name}</p>
                    <p className="text-xs text-stone-400">{i.category}</p>
                  </div>
                  <div className="text-right">
                    <p className="text-sm font-semibold text-red-600">{i.quantity} {i.unit}</p>
                    <p className="text-xs text-stone-400">Min: {i.minStock}</p>
                  </div>
                </div>
              ))}
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
