import React, { useState } from 'react';
import { CreditCard, Loader2, CheckCircle2, XCircle, Download } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { useRazorpay } from '../../hooks/useRazorpay';
import { paymentApi } from '../../api';
import { formatCurrency } from '../../utils/error';
import toast from 'react-hot-toast';

/**
 * PaymentButton
 * Drop this component anywhere you have an orderId and amount.
 *
 * <PaymentButton orderId={order._id} amount={order.total} disabled={order.isPaid} />
 */
export default function PaymentButton({ orderId, amount, disabled, onSuccess, className = '' }) {
  const navigate           = useNavigate();
  const { openCheckout }   = useRazorpay();
  const [status, setStatus] = useState('idle'); // idle | loading | success | failed

  const handlePay = async () => {
    if (!orderId) return toast.error('Order ID is missing.');
    setStatus('loading');

    try {
      // Step 1: Create Razorpay order on backend
      const { data } = await paymentApi.createOrder(orderId);
      const { razorpayOrderId, amountPaise, keyId, prefill, qrCode } = data.data;

      // Step 2: Open Razorpay checkout
      await openCheckout({
        razorpayOrderId,
        amountPaise,
        keyId,
        prefill,
        description: 'DineFlow Restaurant Order',

        onSuccess: async (response) => {
          try {
            // Step 3: Verify on backend
            const verifyRes = await paymentApi.verify({
              ...response,
              orderId,
            });

            setStatus('success');
            toast.success('🎉 Payment successful! Order confirmed.');

            onSuccess?.(verifyRes.data.data);

            // Navigate to my orders after short delay
            setTimeout(() => navigate('/my-orders'), 1500);
          } catch (e) {
            setStatus('failed');
            toast.error(e?.response?.data?.message || 'Payment verification failed.');
          }
        },

        onFailure: (err) => {
          setStatus('failed');
          toast.error(err.description || 'Payment failed. Please try again.');
          setTimeout(() => setStatus('idle'), 3000);
        },

        onDismiss: () => {
          setStatus('idle');
          toast('Payment cancelled.', { icon: '↩' });
        },
      });
    } catch (e) {
      setStatus('failed');
      toast.error(e?.response?.data?.message || 'Could not initiate payment.');
      setTimeout(() => setStatus('idle'), 3000);
    }
  };

  const downloadInvoice = async () => {
    try {
      const res  = await paymentApi.downloadInvoice(orderId);
      const url  = URL.createObjectURL(new Blob([res.data], { type: 'application/pdf' }));
      const link = document.createElement('a');
      link.href     = url;
      link.download = `DineFlow-Invoice-${orderId}.pdf`;
      link.click();
      URL.revokeObjectURL(url);
    } catch {
      toast.error('Invoice download failed.');
    }
  };

  if (status === 'success') {
    return (
      <div className="flex gap-2">
        <div className="flex items-center gap-2 px-4 py-2.5 bg-green-50 text-green-700 rounded-xl text-sm font-semibold border border-green-200">
          <CheckCircle2 className="w-4 h-4"/>
          Payment Successful
        </div>
        <button onClick={downloadInvoice}
          className="flex items-center gap-2 px-4 py-2.5 bg-brand-50 text-brand-700 rounded-xl text-sm font-semibold border border-brand-200 hover:bg-brand-100 transition-colors">
          <Download className="w-4 h-4"/>
          Invoice
        </button>
      </div>
    );
  }

  if (status === 'failed') {
    return (
      <button onClick={handlePay}
        className="flex items-center gap-2 px-4 py-2.5 bg-red-50 text-red-700 rounded-xl text-sm font-semibold border border-red-200 hover:bg-red-100 transition-colors">
        <XCircle className="w-4 h-4"/>
        Retry Payment
      </button>
    );
  }

  return (
    <button
      onClick={handlePay}
      disabled={disabled || status === 'loading'}
      className={`flex items-center gap-2 px-5 py-2.5 bg-brand-600 hover:bg-brand-700 active:bg-brand-800 text-white rounded-xl text-sm font-semibold transition-all disabled:opacity-50 disabled:cursor-not-allowed focus:outline-none focus:ring-2 focus:ring-brand-500 focus:ring-offset-2 ${className}`}>
      {status === 'loading'
        ? <><Loader2 className="w-4 h-4 animate-spin"/>Processing…</>
        : <><CreditCard className="w-4 h-4"/>Pay {amount ? formatCurrency(amount) : 'Now'}</>
      }
    </button>
  );
}
