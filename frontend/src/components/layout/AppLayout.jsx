import React, { useState } from 'react';
import { NavLink, useNavigate } from 'react-router-dom';
import { ChefHat, CreditCard, LayoutDashboard, UtensilsCrossed, ShoppingBag, Receipt, Table2, Package, BarChart3, Users, Shield, LogOut, Menu, X, Bell, ChevronDown, ShoppingCart } from 'lucide-react';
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
  { label:'Payments',  icon:<CreditCard     className="w-4 h-4"/>, to:'/payments', roles:['admin'] },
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
