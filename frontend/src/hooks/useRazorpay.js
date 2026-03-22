import { useCallback } from 'react';

const RAZORPAY_SCRIPT = 'https://checkout.razorpay.com/v1/checkout.js';

const loadRazorpayScript = () =>
  new Promise((resolve) => {
    if (document.querySelector(`script[src="${RAZORPAY_SCRIPT}"]`)) {
      resolve(true);
      return;
    }
    const script = document.createElement('script');
    script.src = RAZORPAY_SCRIPT;
    script.onload  = () => resolve(true);
    script.onerror = () => resolve(false);
    document.body.appendChild(script);
  });

/**
 * useRazorpay — opens Razorpay checkout popup
 *
 * Usage:
 *   const { openCheckout, isLoading } = useRazorpay();
 *   await openCheckout({ razorpayOrderId, amountPaise, prefill, onSuccess, onFailure });
 */
export const useRazorpay = () => {
  const openCheckout = useCallback(async ({
    razorpayOrderId,
    amountPaise,
    currency     = 'INR',
    keyId,
    prefill      = {},
    description  = 'DineFlow Restaurant Order',
    onSuccess,
    onFailure,
    onDismiss,
  }) => {
    const loaded = await loadRazorpayScript();
    if (!loaded) {
      onFailure?.({ message: 'Failed to load Razorpay SDK. Check your internet connection.' });
      return;
    }

    const options = {
      key:         keyId || import.meta.env.VITE_RAZORPAY_KEY_ID,
      amount:      amountPaise,
      currency,
      name:        'DineFlow Restaurant',
      description,
      order_id:    razorpayOrderId,
      image:       '/logo.png', // optional — add your logo

      prefill: {
        name:    prefill.name    || '',
        email:   prefill.email   || '',
        contact: prefill.contact || '',
      },

      theme: { color: '#ea580c' }, // DineFlow brand orange

      // Show all payment methods including UPI QR
      config: {
        display: {
          blocks: {
            utib: { name: 'Pay via UPI', instruments: [{ method: 'upi' }] },
            other: { name: 'Other payment methods', instruments: [
              { method: 'card' },
              { method: 'netbanking' },
              { method: 'wallet' },
            ]},
          },
          sequence: ['block.utib', 'block.other'],
          preferences: { show_default_blocks: false },
        },
      },

      handler: (response) => {
        // Payment successful — send to backend for verification
        onSuccess?.({
          razorpay_order_id:   response.razorpay_order_id,
          razorpay_payment_id: response.razorpay_payment_id,
          razorpay_signature:  response.razorpay_signature,
        });
      },

      modal: {
        ondismiss: () => {
          onDismiss?.();
        },
        confirm_close:   true,
        escape:          false,
        animation:       true,
        backdropclose:   false,
      },
    };

    const rzp = new window.Razorpay(options);

    rzp.on('payment.failed', (response) => {
      onFailure?.({
        code:        response.error.code,
        description: response.error.description,
        reason:      response.error.reason,
        orderId:     response.error.metadata?.order_id,
        paymentId:   response.error.metadata?.payment_id,
      });
    });

    rzp.open();
  }, []);

  return { openCheckout };
};
