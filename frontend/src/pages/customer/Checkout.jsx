import React, { useEffect, useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { ShoppingBag, ArrowLeft, CreditCard, Shield, Zap } from 'lucide-react';
import { orderApi } from '../../api';
import { formatCurrency, formatDateTime } from '../../utils/error';
import PaymentButton from '../../components/payment/PaymentButton';
import { Button } from '../../components/ui';

export default function CheckoutPage() {
  const { orderId }         = useParams();
  const navigate            = useNavigate();
  const [order, setOrder]   = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!orderId) return navigate('/my-orders');
    orderApi.getById(orderId)
      .then(r => setOrder(r.data.data.order))
      .catch(() => navigate('/my-orders'))
      .finally(() => setLoading(false));
  }, [orderId]);

  if (loading) return (
    <div className="min-h-screen flex items-center justify-center">
      <div className="w-10 h-10 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin"/>
    </div>
  );

  if (!order) return null;

  const gst      = order.gst || parseFloat((order.subtotal * 0.18).toFixed(2));
  const total    = order.total || parseFloat((order.subtotal + gst).toFixed(2));

  return (
    <div className="min-h-screen bg-stone-50 p-4 lg:p-8">
      <div className="max-w-2xl mx-auto space-y-6">
        {/* Back */}
        <button onClick={() => navigate('/my-orders')} className="flex items-center gap-2 text-stone-500 hover:text-stone-800 text-sm transition-colors">
          <ArrowLeft className="w-4 h-4"/>Back to orders
        </button>

        <div>
          <h1 className="text-2xl font-display font-bold text-stone-900">Checkout</h1>
          <p className="text-stone-500 text-sm mt-0.5">Review and pay for your order</p>
        </div>

        {/* Order summary card */}
        <div className="bg-white rounded-2xl border border-stone-100 shadow-sm overflow-hidden">
          <div className="flex items-center gap-3 px-5 py-4 border-b border-stone-100 bg-stone-50">
            <ShoppingBag className="w-4 h-4 text-stone-500"/>
            <div>
              <p className="text-sm font-semibold text-stone-900">{order.orderNumber}</p>
              <p className="text-xs text-stone-400">{formatDateTime(order.createdAt)} · {order.orderType}</p>
            </div>
          </div>

          {/* Items */}
          <div className="divide-y divide-stone-50">
            {order.items?.map((item, i) => (
              <div key={i} className="flex items-center justify-between px-5 py-3">
                <div>
                  <p className="text-sm font-medium text-stone-900">{item.name}</p>
                  <p className="text-xs text-stone-400">× {item.quantity} @ {formatCurrency(item.price)}</p>
                </div>
                <p className="text-sm font-semibold text-stone-900">{formatCurrency(item.subtotal)}</p>
              </div>
            ))}
          </div>

          {/* Totals */}
          <div className="px-5 py-4 bg-stone-50 border-t border-stone-100 space-y-2">
            <div className="flex justify-between text-sm text-stone-500"><span>Subtotal</span><span>{formatCurrency(order.subtotal)}</span></div>
            <div className="flex justify-between text-sm text-stone-500"><span>GST (18%)</span><span>{formatCurrency(gst)}</span></div>
            {order.discount > 0 && <div className="flex justify-between text-sm text-green-600"><span>Discount</span><span>−{formatCurrency(order.discount)}</span></div>}
            <div className="flex justify-between font-bold text-stone-900 text-base pt-2 border-t border-stone-200">
              <span>Total</span>
              <span>{formatCurrency(total)}</span>
            </div>
          </div>
        </div>

        {/* Payment section */}
        {order.isPaid
          ? (
            <div className="bg-green-50 border border-green-200 rounded-2xl p-5 text-center">
              <p className="text-green-700 font-semibold">✓ This order has already been paid.</p>
              <Button variant="secondary" size="sm" className="mt-3" onClick={() => navigate('/my-orders')}>View Orders</Button>
            </div>
          )
          : (
            <div className="bg-white rounded-2xl border border-stone-100 shadow-sm p-5 space-y-4">
              <div>
                <h2 className="font-semibold text-stone-900">Payment</h2>
                <p className="text-xs text-stone-400 mt-0.5">Powered by Razorpay · 100% secure</p>
              </div>

              {/* Payment methods icons */}
              <div className="flex items-center gap-3 flex-wrap">
                {['UPI', 'QR', 'Card', 'Net Banking', 'Wallet'].map(m => (
                  <span key={m} className="px-3 py-1 bg-stone-100 text-stone-600 text-xs rounded-lg font-medium">{m}</span>
                ))}
              </div>

              {/* Trust badges */}
              <div className="flex items-center gap-4 text-xs text-stone-400">
                <span className="flex items-center gap-1"><Shield className="w-3.5 h-3.5 text-green-500"/>256-bit SSL</span>
                <span className="flex items-center gap-1"><Zap className="w-3.5 h-3.5 text-brand-500"/>Instant confirmation</span>
                <span className="flex items-center gap-1"><CreditCard className="w-3.5 h-3.5 text-blue-500"/>PCI-DSS compliant</span>
              </div>

              <div className="flex items-center justify-between pt-2 border-t border-stone-100">
                <div>
                  <p className="text-xs text-stone-400">Amount to pay</p>
                  <p className="text-2xl font-bold text-stone-900">{formatCurrency(total)}</p>
                </div>
                <PaymentButton
                  orderId={order._id}
                  amount={total}
                  onSuccess={(data) => {
                    console.log('Payment success:', data);
                  }}
                />
              </div>
            </div>
          )
        }

        <p className="text-center text-xs text-stone-400">
          By proceeding you agree to our terms. Refunds are processed within 5–7 business days.
        </p>
      </div>
    </div>
  );
}
