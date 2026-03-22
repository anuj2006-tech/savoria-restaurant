#!/usr/bin/env bash
# ============================================================
#  Fix: Replace ALL hardcoded "Savoria" with "DineFlow"
#  in every frontend file
#  Run from inside savoria-restaurant folder:
#  bash fix_name_all.sh
# ============================================================

if [ -f "frontend/src/App.jsx" ]; then ROOT=".";
elif [ -f "../frontend/src/App.jsx" ]; then ROOT="..";
else echo "❌ Run from inside savoria-restaurant folder."; exit 1; fi

SRC="$ROOT/frontend/src"

echo "🔄 Replacing all 'Savoria' references with 'DineFlow'..."
echo ""

# ── Login.jsx ──────────────────────────────────────────────
cat > "$SRC/pages/Login.jsx" << 'JSEOF'
import React, { useState } from 'react';
import { Link, useNavigate, useLocation } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { Mail, Lock, Eye, EyeOff, ChefHat } from 'lucide-react';
import toast from 'react-hot-toast';
import { useAuth } from '../context/AuthContext';
import { Input, Button, Alert } from '../components/ui';
import { getAxiosError } from '../utils/error';

export default function Login() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const from = location.state?.from?.pathname;
  const [showPw, setShowPw] = useState(false);
  const [apiErr, setApiErr] = useState('');
  const { register, handleSubmit, formState: { errors, isSubmitting } } = useForm();

  const onSubmit = async d => {
    setApiErr('');
    try {
      await login(d);
      toast.success('Welcome back!');
      navigate(from || '/', { replace: true });
    } catch (e) { setApiErr(getAxiosError(e)); }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-stone-100 via-orange-50 to-stone-100 flex">
      {/* Left branding panel */}
      <div className="hidden lg:flex lg:w-1/2 bg-brand-700 relative overflow-hidden flex-col justify-between p-12">
        <div className="absolute inset-0 opacity-10">
          {[...Array(6)].map((_, i) => (
            <div key={i} className="absolute rounded-full border border-white"
              style={{ width: `${(i+1)*120}px`, height: `${(i+1)*120}px`, top:'50%', left:'50%', transform:'translate(-50%,-50%)' }}/>
          ))}
        </div>
        <div className="relative z-10">
          <div className="flex items-center gap-3 mb-16">
            <div className="w-10 h-10 bg-white/20 rounded-xl flex items-center justify-center">
              <ChefHat className="w-6 h-6 text-white"/>
            </div>
            <span className="text-white font-display font-semibold text-xl">DineFlow</span>
          </div>
          <h1 className="text-white font-display text-5xl font-bold leading-tight mb-6">
            Manage your<br/>restaurant with<br/>confidence.
          </h1>
          <p className="text-orange-200 text-lg">Orders, billing, inventory and your team — all in one place.</p>
        </div>
        <div className="relative z-10 grid grid-cols-3 gap-4">
          {[{l:'Orders/day',v:'500+'},{l:'Tables',v:'50+'},{l:'Roles',v:'3'}].map(s=>(
            <div key={s.l} className="bg-white/10 rounded-2xl p-4">
              <p className="text-white font-display text-2xl font-bold">{s.v}</p>
              <p className="text-orange-200 text-sm mt-1">{s.l}</p>
            </div>
          ))}
        </div>
      </div>

      {/* Right form panel */}
      <div className="flex-1 flex items-center justify-center p-6 lg:p-12">
        <div className="w-full max-w-md animate-slide-up">
          {/* Mobile logo */}
          <div className="flex items-center gap-2 mb-8 lg:hidden">
            <div className="w-9 h-9 bg-brand-600 rounded-xl flex items-center justify-center">
              <ChefHat className="w-5 h-5 text-white"/>
            </div>
            <span className="font-display font-semibold text-lg">DineFlow</span>
          </div>

          <div className="mb-8">
            <h2 className="text-3xl font-display font-bold text-stone-900 mb-2">Welcome back</h2>
            <p className="text-stone-500">Sign in to continue</p>
          </div>

          <form onSubmit={handleSubmit(onSubmit)} className="space-y-4" noValidate>
            {apiErr && <Alert message={apiErr}/>}
            <Input label="Email" type="email" placeholder="you@example.com"
              icon={<Mail className="w-4 h-4"/>} error={errors.email?.message} autoComplete="email"
              {...register('email',{ required:'Required', pattern:{ value:/^\S+@\S+\.\S+$/, message:'Invalid email' } })}/>
            <Input label="Password" type={showPw?'text':'password'} placeholder="••••••••"
              icon={<Lock className="w-4 h-4"/>} error={errors.password?.message} autoComplete="current-password"
              rightElement={
                <button type="button" onClick={()=>setShowPw(!showPw)} className="text-stone-400 hover:text-stone-600">
                  {showPw ? <EyeOff className="w-4 h-4"/> : <Eye className="w-4 h-4"/>}
                </button>
              }
              {...register('password',{ required:'Required' })}/>
            <Button type="submit" fullWidth size="lg" loading={isSubmitting}>Sign in</Button>
          </form>

          <p className="mt-6 text-center text-stone-500 text-sm">
            No account?{' '}<Link to="/signup" className="text-brand-600 hover:text-brand-700 font-semibold">Create one</Link>
          </p>

          <div className="mt-6 p-4 bg-stone-100 rounded-2xl">
            <p className="text-xs font-semibold text-stone-500 uppercase tracking-wide mb-2">Demo credentials</p>
            <div className="space-y-1 text-xs text-stone-600 font-mono">
              <div>admin@dineflow.com &nbsp;/ Admin@1234</div>
              <div>staff@dineflow.com &nbsp;/ Staff@1234</div>
              <div>customer@dineflow.com / Customer@1234</div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
JSEOF
echo "✔ Login.jsx"

# ── Signup.jsx ─────────────────────────────────────────────
cat > "$SRC/pages/Signup.jsx" << 'JSEOF'
import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { Mail, Lock, Eye, EyeOff, User, ChefHat } from 'lucide-react';
import toast from 'react-hot-toast';
import { useAuth } from '../context/AuthContext';
import { Input, Button, Alert } from '../components/ui';
import { getAxiosError } from '../utils/error';

export default function Signup() {
  const { signup } = useAuth();
  const navigate = useNavigate();
  const [showPw, setShowPw] = useState(false);
  const [apiErr, setApiErr] = useState('');
  const { register, handleSubmit, watch, formState: { errors, isSubmitting } } = useForm({ defaultValues: { role: 'customer' } });
  const pw = watch('password', '');

  const onSubmit = async d => {
    setApiErr('');
    try { await signup(d); toast.success('Account created! Welcome to DineFlow.'); navigate('/', { replace: true }); }
    catch (e) { setApiErr(getAxiosError(e)); }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-stone-100 via-orange-50 to-stone-100 flex items-center justify-center p-6">
      <div className="w-full max-w-lg animate-slide-up">
        <div className="text-center mb-8">
          <div className="inline-flex items-center justify-center w-14 h-14 bg-brand-600 rounded-2xl mb-4 shadow-lg shadow-brand-200">
            <ChefHat className="w-8 h-8 text-white"/>
          </div>
          <h1 className="text-3xl font-display font-bold text-stone-900 mb-1">Create account</h1>
          <p className="text-stone-500">Join DineFlow Restaurant Management</p>
        </div>

        <div className="card p-8 shadow-xl shadow-stone-100">
          <form onSubmit={handleSubmit(onSubmit)} className="space-y-4" noValidate>
            {apiErr && <Alert message={apiErr}/>}
            <div>
              <label className="block text-sm font-medium text-stone-700 mb-2">Account type</label>
              <div className="grid grid-cols-2 gap-3">
                {['customer','staff'].map(role=>(
                  <label key={role} className="flex items-center gap-3 p-3.5 border rounded-xl cursor-pointer transition-all has-[:checked]:border-brand-500 has-[:checked]:bg-brand-50 border-stone-200 hover:border-stone-300">
                    <input type="radio" value={role} className="sr-only" {...register('role')}/>
                    <div className="w-8 h-8 rounded-lg bg-stone-100 flex items-center justify-center">
                      {role==='customer'?<User className="w-4 h-4 text-stone-600"/>:<ChefHat className="w-4 h-4 text-stone-600"/>}
                    </div>
                    <div>
                      <p className="text-sm font-semibold capitalize">{role}</p>
                      <p className="text-xs text-stone-400">{role==='customer'?'Order food':'Manage orders'}</p>
                    </div>
                  </label>
                ))}
              </div>
            </div>
            <Input label="Full name" placeholder="John Doe" icon={<User className="w-4 h-4"/>} error={errors.name?.message}
              {...register('name',{ required:'Required', minLength:{ value:2, message:'Min 2 chars' } })}/>
            <Input label="Email" type="email" placeholder="you@example.com" icon={<Mail className="w-4 h-4"/>} error={errors.email?.message}
              {...register('email',{ required:'Required', pattern:{ value:/^\S+@\S+\.\S+$/, message:'Invalid email' } })}/>
            <Input label="Password" type={showPw?'text':'password'} placeholder="Min 8 chars" icon={<Lock className="w-4 h-4"/>} error={errors.password?.message}
              rightElement={<button type="button" onClick={()=>setShowPw(!showPw)} className="text-stone-400">{showPw?<EyeOff className="w-4 h-4"/>:<Eye className="w-4 h-4"/>}</button>}
              {...register('password',{ required:'Required', minLength:{ value:8, message:'Min 8' }, pattern:{ value:/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*])/, message:'Need uppercase, lowercase, number & special char' } })}/>
            <Input label="Confirm password" type={showPw?'text':'password'} placeholder="Repeat" icon={<Lock className="w-4 h-4"/>} error={errors.confirmPassword?.message}
              {...register('confirmPassword',{ required:'Required', validate: v=>v===pw||'Passwords do not match' })}/>
            <Button type="submit" fullWidth size="lg" loading={isSubmitting}>Create account</Button>
          </form>
        </div>
        <p className="mt-6 text-center text-stone-500 text-sm">
          Have an account?{' '}<Link to="/login" className="text-brand-600 font-semibold">Sign in</Link>
        </p>
      </div>
    </div>
  );
}
JSEOF
echo "✔ Signup.jsx"

# ── AppLayout.jsx ──────────────────────────────────────────
cat > "$SRC/components/layout/AppLayout.jsx" << 'JSEOF'
import React, { useState } from 'react';
import { NavLink, useNavigate } from 'react-router-dom';
import { ChefHat, LayoutDashboard, UtensilsCrossed, ShoppingBag, Receipt, Table2, Package, BarChart3, Users, Shield, LogOut, Menu, X, Bell, ChevronDown, ShoppingCart } from 'lucide-react';
import { clsx } from 'clsx';
import { useAuth } from '../../context/AuthContext';
import { RoleBadge } from '../ui';
import toast from 'react-hot-toast';

const NAV = [
  { label:'Dashboard', icon:<LayoutDashboard className="w-4 h-4"/>, to:'/admin',    roles:['admin'] },
  { label:'Dashboard', icon:<LayoutDashboard className="w-4 h-4"/>, to:'/staff',    roles:['staff'] },
  { label:'Home',      icon:<LayoutDashboard className="w-4 h-4"/>, to:'/customer', roles:['customer'] },
  { label:'Menu',      icon:<UtensilsCrossed className="w-4 h-4"/>, to:'/menu',     roles:['admin','staff','customer'] },
  { label:'Orders',    icon:<ShoppingBag    className="w-4 h-4"/>, to:'/orders',   roles:['admin','staff'] },
  { label:'My Orders', icon:<ShoppingCart   className="w-4 h-4"/>, to:'/my-orders',roles:['customer'] },
  { label:'Billing',   icon:<Receipt        className="w-4 h-4"/>, to:'/billing',  roles:['admin','staff'] },
  { label:'Tables',    icon:<Table2         className="w-4 h-4"/>, to:'/tables',   roles:['admin','staff'] },
  { label:'Inventory', icon:<Package        className="w-4 h-4"/>, to:'/inventory',roles:['admin'] },
  { label:'Analytics', icon:<BarChart3      className="w-4 h-4"/>, to:'/analytics',roles:['admin'] },
  { label:'Customers', icon:<Users          className="w-4 h-4"/>, to:'/customers',roles:['admin'] },
  { label:'Users',     icon:<Shield         className="w-4 h-4"/>, to:'/users',    roles:['admin'] },
];

export default function AppLayout({ children }) {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const [open, setOpen] = useState(false);
  const nav = NAV.filter(n => user && n.roles.includes(user.role));

  const handleLogout = async () => { await logout(); toast.success('Logged out'); navigate('/login'); };

  const Sidebar = () => (
    <div className="flex flex-col h-full">
      {/* Logo */}
      <div className="flex items-center gap-3 px-5 py-5 border-b border-stone-100">
        <div className="w-9 h-9 bg-brand-600 rounded-xl flex items-center justify-center flex-shrink-0">
          <ChefHat className="w-5 h-5 text-white"/>
        </div>
        <div>
          <p className="font-display font-bold text-stone-900 text-base leading-none">DineFlow</p>
          <p className="text-stone-400 text-xs mt-0.5">Restaurant OS</p>
        </div>
      </div>

      {/* Nav links */}
      <nav className="flex-1 px-3 py-4 space-y-0.5 overflow-y-auto">
        {nav.map(item => (
          <NavLink key={item.to} to={item.to} end onClick={() => setOpen(false)}
            className={({ isActive }) => clsx(
              'flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium transition-all',
              isActive ? 'bg-brand-50 text-brand-700' : 'text-stone-600 hover:bg-stone-50 hover:text-stone-900'
            )}>
            {item.icon}{item.label}
          </NavLink>
        ))}
      </nav>

      {/* Footer */}
      <div className="px-3 pb-4 border-t border-stone-100 pt-3">
        <button onClick={handleLogout} className="flex items-center gap-3 px-3 py-2.5 w-full rounded-xl text-sm font-medium text-red-500 hover:bg-red-50 transition-all">
          <LogOut className="w-4 h-4"/>Sign out
        </button>
        <div className="flex items-center gap-3 px-3 py-2 mt-1">
          <div className="w-8 h-8 bg-brand-100 rounded-full flex items-center justify-center text-brand-700 font-bold text-xs flex-shrink-0">
            {user?.name.charAt(0).toUpperCase()}
          </div>
          <div className="min-w-0">
            <p className="text-sm font-semibold text-stone-900 truncate">{user?.name}</p>
            <p className="text-xs text-stone-400 truncate">{user?.email}</p>
          </div>
        </div>
      </div>
    </div>
  );

  return (
    <div className="flex h-screen bg-stone-50 overflow-hidden">
      {/* Desktop sidebar */}
      <aside className="hidden lg:flex w-60 flex-col bg-white border-r border-stone-100 flex-shrink-0">
        <Sidebar/>
      </aside>

      {/* Mobile sidebar */}
      {open && (
        <div className="lg:hidden fixed inset-0 z-50 flex">
          <div className="fixed inset-0 bg-black/30" onClick={() => setOpen(false)}/>
          <aside className="relative w-64 bg-white flex flex-col shadow-xl">
            <button onClick={() => setOpen(false)} className="absolute top-4 right-4 text-stone-400"><X className="w-5 h-5"/></button>
            <Sidebar/>
          </aside>
        </div>
      )}

      {/* Main area */}
      <div className="flex-1 flex flex-col overflow-hidden">
        <header className="bg-white border-b border-stone-100 px-4 lg:px-6 py-3 flex items-center justify-between flex-shrink-0">
          <button className="lg:hidden text-stone-500" onClick={() => setOpen(true)}><Menu className="w-5 h-5"/></button>
          <div className="flex items-center gap-3 ml-auto">
            <button className="relative w-9 h-9 rounded-xl bg-stone-50 hover:bg-stone-100 flex items-center justify-center">
              <Bell className="w-4 h-4 text-stone-600"/>
              <span className="absolute top-1.5 right-1.5 w-2 h-2 bg-red-500 rounded-full"/>
            </button>
            <div className="flex items-center gap-2 bg-stone-50 rounded-xl px-3 py-2">
              <div className="w-7 h-7 bg-brand-100 rounded-full flex items-center justify-center text-brand-700 font-bold text-xs">
                {user?.name.charAt(0).toUpperCase()}
              </div>
              <span className="hidden sm:block text-xs font-semibold text-stone-900">{user?.name}</span>
              {user && <RoleBadge role={user.role}/>}
              <ChevronDown className="w-3 h-3 text-stone-400"/>
            </div>
          </div>
        </header>
        <main className="flex-1 overflow-y-auto p-4 lg:p-6">{children}</main>
      </div>
    </div>
  );
}
JSEOF
echo "✔ AppLayout.jsx"

# ── AdminDashboard.jsx ────────────────────────────────────
cat > "$SRC/pages/admin/AdminDashboard.jsx" << 'JSEOF'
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
JSEOF
echo "✔ AdminDashboard.jsx"

# ── StaffDashboard.jsx ────────────────────────────────────
cat > "$SRC/pages/staff/StaffDashboard.jsx" << 'JSEOF'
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
JSEOF
echo "✔ StaffDashboard.jsx"

# ── CustomerDashboard.jsx ─────────────────────────────────
cat > "$SRC/pages/customer/CustomerDashboard.jsx" << 'JSEOF'
import React, { useEffect, useState } from 'react';
import { UtensilsCrossed, ShoppingBag, ArrowRight } from 'lucide-react';
import { useAuth } from '../../context/AuthContext';
import { orderApi } from '../../api';
import { StatusBadge } from '../../components/ui';
import { formatCurrency, formatDate } from '../../utils/error';
import { useNavigate } from 'react-router-dom';

export default function CustomerDashboard() {
  const { user }      = useAuth();
  const navigate      = useNavigate();
  const [orders, setOrders]   = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    orderApi.getMyOrders().then(r => setOrders(r.data.data.orders)).finally(() => setLoading(false));
  }, []);

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Hero banner */}
      <div className="card p-6 bg-gradient-to-r from-brand-600 to-brand-700 border-0 rounded-2xl">
        <div className="flex items-center justify-between">
          <div>
            <p className="text-orange-200 text-sm font-medium">Welcome back,</p>
            <h1 className="text-2xl font-display font-bold text-white mt-1">{user?.name}</h1>
            <p className="text-orange-200 text-xs mt-1">DineFlow Restaurant</p>
            <div className="flex items-center gap-2 mt-3">
              <div className="bg-white/20 rounded-xl px-3 py-1.5">
                <p className="text-white text-xs">Loyalty Points</p>
                <p className="text-white text-xl font-bold">{user?.loyaltyPoints || 0}</p>
              </div>
              <div className="bg-white/20 rounded-xl px-3 py-1.5">
                <p className="text-white text-xs">Total Orders</p>
                <p className="text-white text-xl font-bold">{orders.length}</p>
              </div>
            </div>
          </div>
          <div className="w-20 h-20 bg-white/10 rounded-2xl flex items-center justify-center">
            <UtensilsCrossed className="w-10 h-10 text-white/60"/>
          </div>
        </div>
      </div>

      {/* Quick actions */}
      <div className="grid grid-cols-2 gap-4">
        <button onClick={() => navigate('/menu')}
          className="card p-5 text-left hover:shadow-md transition-all hover:border-brand-200 group">
          <div className="w-10 h-10 bg-brand-50 rounded-xl flex items-center justify-center mb-3">
            <UtensilsCrossed className="w-5 h-5 text-brand-600"/>
          </div>
          <p className="font-semibold text-stone-900">Browse Menu</p>
          <p className="text-xs text-stone-400 mt-0.5">See all dishes</p>
        </button>
        <button onClick={() => navigate('/my-orders')}
          className="card p-5 text-left hover:shadow-md transition-all hover:border-brand-200 group">
          <div className="w-10 h-10 bg-orange-50 rounded-xl flex items-center justify-center mb-3">
            <ShoppingBag className="w-5 h-5 text-brand-600"/>
          </div>
          <p className="font-semibold text-stone-900">Place Order</p>
          <p className="text-xs text-stone-400 mt-0.5">Order food now</p>
        </button>
      </div>

      {/* Order history */}
      <div className="card overflow-hidden">
        <div className="flex items-center justify-between px-5 py-4 border-b border-stone-100">
          <h2 className="font-semibold text-stone-900 text-sm flex items-center gap-2">
            <span className="w-5 h-5 rounded-full bg-green-100 flex items-center justify-center text-green-600 text-xs">✓</span>
            Order History
          </h2>
          <button onClick={() => navigate('/my-orders')} className="text-xs text-brand-600 hover:text-brand-700 font-medium flex items-center gap-1">
            View all <ArrowRight className="w-3 h-3"/>
          </button>
        </div>
        {loading
          ? <div className="p-6 flex justify-center"><div className="w-7 h-7 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin"/></div>
          : orders.length === 0
            ? <div className="p-8 text-center text-stone-400 text-sm">No orders yet. Browse the menu!</div>
            : (
              <div className="divide-y divide-stone-50">
                {orders.slice(0, 5).map(o => (
                  <div key={o._id} className="flex items-center justify-between px-5 py-3.5">
                    <div>
                      <p className="text-sm font-semibold text-stone-900">{o.orderNumber}</p>
                      <p className="text-xs text-stone-400">{formatDate(o.createdAt)} · {o.items?.length} item(s)</p>
                    </div>
                    <div className="flex items-center gap-3">
                      <StatusBadge status={o.status}/>
                      <p className="text-sm font-semibold">{formatCurrency(o.total)}</p>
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
JSEOF
echo "✔ CustomerDashboard.jsx"

# ── index.html browser tab title ─────────────────────────
sed -i 's|<title>.*</title>|<title>DineFlow | Restaurant Management</title>|' "$ROOT/frontend/index.html"
echo "✔ index.html title"

# ── Also update demo credentials in Login to use dineflow emails ──
# (already done above in Login.jsx)

echo ""
echo "════════════════════════════════════════════════"
echo "✅  All done! DineFlow branding applied to:"
echo "   • Login page   (logo + branding panel)"
echo "   • Signup page  (header + welcome message)"
echo "   • Sidebar      (logo on every dashboard)"
echo "   • Admin dashboard  (greeting + subtitle)"
echo "   • Staff dashboard  (greeting + subtitle)"
echo "   • Customer dashboard (banner + subtitle)"
echo "   • Browser tab title"
echo "════════════════════════════════════════════════"
echo ""
echo "Vite will hot-reload all changes automatically."
echo "Open: http://localhost:5175"
