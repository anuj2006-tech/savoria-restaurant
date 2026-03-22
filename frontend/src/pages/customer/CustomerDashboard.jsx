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
