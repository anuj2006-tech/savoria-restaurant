const router  = require('express').Router();
const rateLimit = require('express-rate-limit');
const {
  createOrder,
  verifyPayment,
  getPaymentByOrder,
  downloadInvoice,
  getAllPayments,
  webhook,
} = require('../controllers/payment.controller');
const { protect, adminOnly, staffAndAdmin } = require('../middleware/auth.middleware');

// Strict rate limit on payment creation
const payLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 20,
  message: { success: false, message: 'Too many payment requests. Try again in 15 minutes.' },
});

// ── Public webhook (no auth — verified via signature) ─────────────────────────
router.post('/webhook', express_raw_body(), webhook);

// ── Authenticated routes ───────────────────────────────────────────────────────
router.post('/create-order', protect, payLimiter, createOrder);
router.post('/verify',       protect, verifyPayment);

// ── Invoice / payment info ─────────────────────────────────────────────────────
router.get('/invoice/:orderId', protect, downloadInvoice);
router.get('/all',              protect, staffAndAdmin, getAllPayments);
router.get('/:orderId',         protect, getPaymentByOrder);

// Helper: raw body for webhook signature verification
function express_raw_body() {
  return (req, res, next) => {
    req.rawBody = '';
    req.on('data', chunk => { req.rawBody += chunk; });
    req.on('end', () => next());
  };
}

module.exports = router;
