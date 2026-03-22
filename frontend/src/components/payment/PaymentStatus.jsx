import React, { useEffect, useState } from 'react';
import { CheckCircle2, XCircle, Clock, CreditCard, Download, QrCode } from 'lucide-react';
import { paymentApi } from '../../api';
import { formatCurrency, formatDateTime } from '../../utils/error';
import toast from 'react-hot-toast';

/**
 * PaymentStatus
 * Shows payment details for a given orderId.
 * <PaymentStatus orderId={order._id} />
 */
export default function PaymentStatus({ orderId }) {
  const [payment, setPayment]   = useState(null);
  const [loading, setLoading]   = useState(true);
  const [showQR,  setShowQR]    = useState(false);

  useEffect(() => {
    if (!orderId) return;
    paymentApi.getByOrder(orderId)
      .then(r => setPayment(r.data.data.payment))
      .catch(() => setPayment(null))
      .finally(() => setLoading(false));
  }, [orderId]);

  const downloadInvoice = async () => {
    try {
      const res  = await paymentApi.downloadInvoice(orderId);
      const url  = URL.createObjectURL(new Blob([res.data], { type: 'application/pdf' }));
      const link = document.createElement('a');
      link.href = url; link.download = `DineFlow-Invoice-${payment?.invoiceNumber || orderId}.pdf`; link.click();
      URL.revokeObjectURL(url);
    } catch { toast.error('Invoice download failed.'); }
  };

  if (loading) return (
    <div className="flex items-center gap-2 text-stone-400 text-sm">
      <div className="w-4 h-4 border-2 border-stone-300 border-t-brand-500 rounded-full animate-spin"/>
      Loading payment…
    </div>
  );

  if (!payment) return null;

  const icons = { paid: <CheckCircle2 className="w-5 h-5 text-green-500"/>, failed: <XCircle className="w-5 h-5 text-red-500"/>, created: <Clock className="w-5 h-5 text-yellow-500"/>, pending: <Clock className="w-5 h-5 text-yellow-500"/> };
  const colors = { paid: 'bg-green-50 border-green-200 text-green-800', failed: 'bg-red-50 border-red-200 text-red-800', created: 'bg-yellow-50 border-yellow-200 text-yellow-800', pending: 'bg-yellow-50 border-yellow-200 text-yellow-800' };

  return (
    <div className={`border rounded-xl p-4 ${colors[payment.status] || 'bg-stone-50 border-stone-200'}`}>
      <div className="flex items-start justify-between">
        <div className="flex items-center gap-2">
          {icons[payment.status] || <CreditCard className="w-5 h-5"/>}
          <div>
            <p className="font-semibold text-sm capitalize">{payment.status === 'paid' ? 'Payment Confirmed' : `Payment ${payment.status}`}</p>
            {payment.invoiceNumber && <p className="text-xs opacity-70">{payment.invoiceNumber}</p>}
          </div>
        </div>
        <p className="font-bold text-sm">{formatCurrency(payment.amountRupees)}</p>
      </div>

      {payment.status === 'paid' && (
        <div className="mt-3 space-y-1 text-xs opacity-80">
          {payment.razorpayPaymentId && <p>Payment ID: {payment.razorpayPaymentId}</p>}
          {payment.method && <p>Method: {payment.method?.toUpperCase()}{payment.vpa ? ` · ${payment.vpa}` : ''}</p>}
          {payment.paidAt && <p>Paid at: {formatDateTime(payment.paidAt)}</p>}
        </div>
      )}

      {payment.status === 'paid' && (
        <div className="flex gap-2 mt-3">
          <button onClick={downloadInvoice}
            className="flex items-center gap-1.5 px-3 py-1.5 bg-white border border-current/20 rounded-lg text-xs font-medium hover:opacity-90 transition-opacity">
            <Download className="w-3.5 h-3.5"/>Download Invoice
          </button>
          {payment.qrCode && (
            <button onClick={() => setShowQR(!showQR)}
              className="flex items-center gap-1.5 px-3 py-1.5 bg-white border border-current/20 rounded-lg text-xs font-medium hover:opacity-90 transition-opacity">
              <QrCode className="w-3.5 h-3.5"/>QR Code
            </button>
          )}
        </div>
      )}

      {showQR && payment.qrCode && (
        <div className="mt-3 flex flex-col items-center">
          <img src={payment.qrCode} alt="Order QR" className="w-32 h-32 rounded-lg border border-current/20"/>
          <p className="text-xs opacity-60 mt-1">Order reference QR</p>
        </div>
      )}
    </div>
  );
}
