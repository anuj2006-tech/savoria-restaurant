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
