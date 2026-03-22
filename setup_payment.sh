#!/usr/bin/env bash
# ============================================================
#  DineFlow — Razorpay Payment Gateway Integration
#  Complete Production-Ready Setup
#  Run from inside savoria-restaurant folder:
#  bash setup_payment.sh
# ============================================================
set -e
CYAN='\033[0;36m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BOLD='\033[1m'; RED='\033[0;31m'; NC='\033[0m'
log() { echo -e "${CYAN}▶ $1${NC}"; }
ok()  { echo -e "${GREEN}✔ $1${NC}"; }
warn(){ echo -e "${YELLOW}⚠ $1${NC}"; }

if [ -f "backend/server.js" ]; then ROOT=".";
elif [ -f "../backend/server.js" ]; then ROOT="..";
else echo -e "${RED}❌ Run from inside savoria-restaurant folder.${NC}"; exit 1; fi

echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║  💳  DineFlow — Razorpay Payment Gateway Integration      ║${NC}"
echo -e "${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""

# ─────────────────────────────────────────────────────────────
# 1. Install backend dependencies
# ─────────────────────────────────────────────────────────────
log "Installing Razorpay + dependencies..."
cd "$ROOT/backend"
npm install razorpay qrcode pdfkit --save --silent
cd - > /dev/null
ok "razorpay, qrcode, pdfkit installed"

# ─────────────────────────────────────────────────────────────
# 2. Update .env
# ─────────────────────────────────────────────────────────────
log "Adding Razorpay env variables..."
cat >> "$ROOT/backend/.env" << 'EOF'

# ── Razorpay ──────────────────────────────────────────────
RAZORPAY_KEY_ID=rzp_test_REPLACE_WITH_YOUR_KEY_ID
RAZORPAY_SECRET=REPLACE_WITH_YOUR_SECRET
RAZORPAY_CURRENCY=INR
RAZORPAY_COMPANY_NAME=DineFlow Restaurant
EOF
ok ".env updated (replace KEY_ID and SECRET with your Razorpay credentials)"

# ─────────────────────────────────────────────────────────────
# 3. Payment Model
# ─────────────────────────────────────────────────────────────
log "Creating Payment model..."
cat > "$ROOT/backend/models/payment.model.js" << 'EOF'
const mongoose = require('mongoose');

const paymentSchema = new mongoose.Schema({
  // Links
  order: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Order',
    required: true,
    unique: true,
  },
  customer: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
  },

  // Razorpay identifiers
  razorpayOrderId:   { type: String, required: true, unique: true },
  razorpayPaymentId: { type: String },
  razorpaySignature: { type: String },

  // Amount (always in paise for Razorpay, stored in paise)
  amountPaise:   { type: Number, required: true },
  amountRupees:  { type: Number, required: true },
  currency:      { type: String, default: 'INR' },

  // Status lifecycle
  status: {
    type: String,
    enum: ['created', 'pending', 'paid', 'failed', 'refunded'],
    default: 'created',
  },

  // Payment method captured from webhook/response
  method:       { type: String }, // upi | card | netbanking | wallet
  bank:         { type: String },
  wallet:       { type: String },
  vpa:          { type: String }, // UPI VPA

  // Invoice
  invoiceNumber: { type: String, unique: true, sparse: true },
  invoiceUrl:    { type: String },

  // QR code (base64 data URL)
  qrCode:        { type: String },

  // Timestamps
  paidAt:        { type: Date },
  failedAt:      { type: Date },
  failureReason: { type: String },

  // Raw Razorpay response stored for audit
  rawResponse:   { type: mongoose.Schema.Types.Mixed },
}, { timestamps: true });

// Auto-generate invoice number on save when paid
paymentSchema.pre('save', function (next) {
  if (this.status === 'paid' && !this.invoiceNumber) {
    const ts  = Date.now().toString().slice(-6);
    const rand = Math.floor(Math.random() * 1000).toString().padStart(3, '0');
    this.invoiceNumber = `INV-DF-${ts}-${rand}`;
    this.paidAt = this.paidAt || new Date();
  }
  if (this.status === 'failed' && !this.failedAt) {
    this.failedAt = new Date();
  }
  next();
});

paymentSchema.index({ razorpayOrderId: 1 });
paymentSchema.index({ order: 1 });
paymentSchema.index({ status: 1, createdAt: -1 });

module.exports = mongoose.model('Payment', paymentSchema);
EOF
ok "payment.model.js created"

# ─────────────────────────────────────────────────────────────
# 4. Razorpay config helper
# ─────────────────────────────────────────────────────────────
log "Creating Razorpay config..."
cat > "$ROOT/backend/config/razorpay.js" << 'EOF'
const Razorpay = require('razorpay');

let instance = null;

const getRazorpay = () => {
  if (!instance) {
    if (!process.env.RAZORPAY_KEY_ID || process.env.RAZORPAY_KEY_ID.includes('REPLACE')) {
      throw new Error('RAZORPAY_KEY_ID is not configured. Add it to your .env file.');
    }
    if (!process.env.RAZORPAY_SECRET || process.env.RAZORPAY_SECRET.includes('REPLACE')) {
      throw new Error('RAZORPAY_SECRET is not configured. Add it to your .env file.');
    }
    instance = new Razorpay({
      key_id:     process.env.RAZORPAY_KEY_ID,
      key_secret: process.env.RAZORPAY_SECRET,
    });
  }
  return instance;
};

module.exports = { getRazorpay };
EOF
ok "razorpay.js config created"

# ─────────────────────────────────────────────────────────────
# 5. Payment Controller (core logic)
# ─────────────────────────────────────────────────────────────
log "Creating payment controller..."
cat > "$ROOT/backend/controllers/payment.controller.js" << 'EOF'
const crypto      = require('crypto');
const QRCode      = require('qrcode');
const PDFDocument = require('pdfkit');
const Payment     = require('../models/payment.model');
const Order       = require('../models/order.model');
const User        = require('../models/user.model');
const { getRazorpay } = require('../config/razorpay');

// ─── Helpers ──────────────────────────────────────────────────────────────────

const rupeesToPaise = (amount) => Math.round(parseFloat(amount) * 100);

const verifySignature = (razorpayOrderId, razorpayPaymentId, signature) => {
  const body    = `${razorpayOrderId}|${razorpayPaymentId}`;
  const expected = crypto
    .createHmac('sha256', process.env.RAZORPAY_SECRET)
    .update(body)
    .digest('hex');
  return expected === signature;
};

// ─── POST /api/payment/create-order ───────────────────────────────────────────
// Creates a Razorpay order and a local Payment document.
// Called BEFORE opening the Razorpay checkout popup.
const createOrder = async (req, res, next) => {
  try {
    const { orderId } = req.body;

    if (!orderId) {
      return res.status(400).json({ success: false, message: 'orderId is required.' });
    }

    // 1. Find the restaurant order
    const order = await Order.findById(orderId).populate('customer', 'name email phone');
    if (!order) {
      return res.status(404).json({ success: false, message: 'Order not found.' });
    }
    if (order.isPaid) {
      return res.status(400).json({ success: false, message: 'Order is already paid.' });
    }

    // 2. Check for existing pending payment (avoid duplicates)
    const existing = await Payment.findOne({ order: orderId, status: { $in: ['created', 'pending'] } });
    if (existing) {
      return res.status(200).json({
        success: true,
        message: 'Existing payment order returned.',
        data: {
          razorpayOrderId: existing.razorpayOrderId,
          amountPaise:     existing.amountPaise,
          amountRupees:    existing.amountRupees,
          currency:        existing.currency,
          paymentDbId:     existing._id,
          keyId:           process.env.RAZORPAY_KEY_ID,
        },
      });
    }

    // 3. Calculate amount with GST
    const gstRate   = parseFloat(process.env.GST_RATE) || 0.18;
    const subtotal  = order.subtotal || order.items.reduce((s, i) => s + i.subtotal, 0);
    const gst       = parseFloat((subtotal * gstRate).toFixed(2));
    const totalRs   = parseFloat((subtotal + gst - (order.discount || 0)).toFixed(2));
    const amountPaise = rupeesToPaise(totalRs);

    // 4. Create Razorpay order
    const razorpay = getRazorpay();
    const rzpOrder = await razorpay.orders.create({
      amount:   amountPaise,
      currency: process.env.RAZORPAY_CURRENCY || 'INR',
      receipt:  `rcpt_${orderId.toString().slice(-10)}`,
      notes: {
        orderId:        orderId.toString(),
        restaurantName: 'DineFlow Restaurant',
        customerName:   order.customer?.name || 'Guest',
        customerEmail:  order.customer?.email || '',
        items:          order.items.length,
      },
    });

    // 5. Generate QR code (encodes the Razorpay order ID for reference)
    const qrPayload = JSON.stringify({
      orderId:        orderId.toString(),
      razorpayOrder:  rzpOrder.id,
      amount:         totalRs,
      currency:       'INR',
      restaurant:     'DineFlow',
    });
    const qrCode = await QRCode.toDataURL(qrPayload, { width: 300, margin: 2 });

    // 6. Save Payment document
    const payment = await Payment.create({
      order:           orderId,
      customer:        order.customer?._id || req.user._id,
      razorpayOrderId: rzpOrder.id,
      amountPaise,
      amountRupees:    totalRs,
      currency:        'INR',
      status:          'created',
      qrCode,
      rawResponse:     rzpOrder,
    });

    // 7. Update order status to pending_payment
    await Order.findByIdAndUpdate(orderId, { status: 'Pending', paymentStatus: 'pending_payment' });

    res.status(201).json({
      success: true,
      message: 'Razorpay order created.',
      data: {
        razorpayOrderId: rzpOrder.id,
        amountPaise,
        amountRupees:    totalRs,
        currency:        'INR',
        paymentDbId:     payment._id,
        qrCode,
        keyId:           process.env.RAZORPAY_KEY_ID,
        prefill: {
          name:    order.customer?.name  || '',
          email:   order.customer?.email || '',
          contact: order.customer?.phone || '',
        },
      },
    });
  } catch (e) { next(e); }
};

// ─── POST /api/payment/verify ─────────────────────────────────────────────────
// Verifies Razorpay signature. Called after user completes payment in popup.
const verifyPayment = async (req, res, next) => {
  try {
    const {
      razorpay_order_id,
      razorpay_payment_id,
      razorpay_signature,
      orderId,
    } = req.body;

    if (!razorpay_order_id || !razorpay_payment_id || !razorpay_signature) {
      return res.status(400).json({ success: false, message: 'Missing payment verification fields.' });
    }

    // 1. Verify HMAC signature — NEVER trust frontend
    const isValid = verifySignature(razorpay_order_id, razorpay_payment_id, razorpay_signature);

    if (!isValid) {
      // Mark payment as failed
      await Payment.findOneAndUpdate(
        { razorpayOrderId: razorpay_order_id },
        {
          status:          'failed',
          failedAt:        new Date(),
          failureReason:   'Signature verification failed',
          razorpayPaymentId: razorpay_payment_id,
        }
      );
      await Order.findByIdAndUpdate(orderId, { paymentStatus: 'failed' });

      return res.status(400).json({
        success: false,
        message: 'Payment verification failed. Possible fraud attempt.',
        code:    'SIGNATURE_MISMATCH',
      });
    }

    // 2. Fetch payment details from Razorpay to get method info
    const razorpay = getRazorpay();
    let rzpPayment = null;
    try {
      rzpPayment = await razorpay.payments.fetch(razorpay_payment_id);
    } catch (e) {
      console.warn('Could not fetch Razorpay payment details:', e.message);
    }

    // 3. Update Payment document
    const payment = await Payment.findOneAndUpdate(
      { razorpayOrderId: razorpay_order_id },
      {
        status:             'paid',
        razorpayPaymentId:  razorpay_payment_id,
        razorpaySignature:  razorpay_signature,
        paidAt:             new Date(),
        method:             rzpPayment?.method   || 'unknown',
        bank:               rzpPayment?.bank     || undefined,
        wallet:             rzpPayment?.wallet   || undefined,
        vpa:                rzpPayment?.vpa      || undefined,
        rawResponse:        rzpPayment || {},
      },
      { new: true }
    );

    if (!payment) {
      return res.status(404).json({ success: false, message: 'Payment record not found.' });
    }

    // 4. Update order — confirmed + mark paid
    const order = await Order.findByIdAndUpdate(
      payment.order,
      {
        status:           'Preparing',
        isPaid:           true,
        paymentStatus:    'paid',
        paymentMethod:    rzpPayment?.method || 'Online',
        paymentId:        razorpay_payment_id,
        statusHistory:    [{ status: 'Preparing', updatedBy: req.user?._id }],
      },
      { new: true }
    ).populate('items.menuItem', 'name').populate('customer', 'name email');

    // 5. Award loyalty points (1 point per ₹10)
    if (order?.customer) {
      const pts = Math.floor(payment.amountRupees / 10);
      await User.findByIdAndUpdate(order.customer._id, {
        $inc: { loyaltyPoints: pts, totalSpend: payment.amountRupees },
      });
    }

    // 6. Auto-generate invoice number (triggered by pre-save hook)
    await payment.save();

    res.status(200).json({
      success:  true,
      message:  'Payment verified and order confirmed!',
      data: {
        paymentId:     razorpay_payment_id,
        invoiceNumber: payment.invoiceNumber,
        orderId:       payment.order,
        amountPaid:    payment.amountRupees,
        method:        payment.method,
        paidAt:        payment.paidAt,
      },
    });
  } catch (e) { next(e); }
};

// ─── GET /api/payment/:orderId ────────────────────────────────────────────────
const getPaymentByOrder = async (req, res, next) => {
  try {
    const payment = await Payment.findOne({ order: req.params.orderId })
      .populate('order', 'orderNumber items subtotal gst total table')
      .populate('customer', 'name email phone');
    if (!payment) {
      return res.status(404).json({ success: false, message: 'No payment found for this order.' });
    }
    res.json({ success: true, data: { payment } });
  } catch (e) { next(e); }
};

// ─── GET /api/payment/invoice/:orderId — PDF download ─────────────────────────
const downloadInvoice = async (req, res, next) => {
  try {
    const payment = await Payment.findOne({ order: req.params.orderId })
      .populate({
        path:     'order',
        populate: [
          { path: 'items.menuItem', select: 'name category' },
          { path: 'table', select: 'tableNumber' },
        ],
      })
      .populate('customer', 'name email phone');

    if (!payment) {
      return res.status(404).json({ success: false, message: 'Payment not found for this order.' });
    }
    if (payment.status !== 'paid') {
      return res.status(400).json({ success: false, message: 'Invoice only available for paid orders.' });
    }

    const order = payment.order;
    const doc   = new PDFDocument({ margin: 50, size: 'A4' });

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename=DineFlow-Invoice-${payment.invoiceNumber}.pdf`);
    doc.pipe(res);

    // ── Orange header band ────────────────────────────────────────────────────
    doc.rect(0, 0, 595, 115).fill('#ea580c');

    // Logo text
    doc.fillColor('#ffffff').fontSize(30).font('Helvetica-Bold').text('DineFlow', 50, 28);
    doc.fontSize(11).font('Helvetica').text('Restaurant Management System', 50, 66);
    doc.fontSize(8).text('123 Food Street, Mumbai, MH 400001  |  GST: 27ABCDE1234F1Z5  |  support@dineflow.com', 50, 86);

    // Invoice badge (top-right)
    doc.roundedRect(400, 18, 150, 80, 8).fill('#c2410c');
    doc.fillColor('#fde8d8').fontSize(8).font('Helvetica-Bold').text('INVOICE', 418, 28);
    doc.fillColor('#ffffff').fontSize(13).font('Helvetica-Bold').text(payment.invoiceNumber, 418, 42, { width: 120 });
    doc.fontSize(8).font('Helvetica');
    doc.text(`Date: ${new Date(payment.paidAt).toLocaleDateString('en-IN', { day:'2-digit', month:'short', year:'numeric' })}`, 418, 64);
    doc.text(`Time: ${new Date(payment.paidAt).toLocaleTimeString('en-IN', { hour:'2-digit', minute:'2-digit' })}`, 418, 77);

    // ── PAID stamp ────────────────────────────────────────────────────────────
    doc.save();
    doc.rotate(-30, { origin: [470, 160] });
    doc.roundedRect(400, 130, 100, 38, 4).stroke('#22c55e').lineWidth(2.5);
    doc.fillColor('#22c55e').fontSize(18).font('Helvetica-Bold').text('PAID', 418, 140);
    doc.restore();

    // ── Bill To / Payment Info section ────────────────────────────────────────
    const infoY = 130;
    doc.fillColor('#ea580c').fontSize(7).font('Helvetica-Bold').text('BILL TO', 50, infoY);
    doc.fillColor('#1a1a1a').fontSize(11).font('Helvetica-Bold').text(payment.customer?.name || 'Walk-in Customer', 50, infoY + 13);
    doc.fontSize(8).font('Helvetica').fillColor('#555555');
    if (payment.customer?.email) doc.text(payment.customer.email, 50, infoY + 28);
    if (payment.customer?.phone) doc.text(payment.customer.phone, 50, infoY + 40);

    doc.fillColor('#ea580c').fontSize(7).font('Helvetica-Bold').text('PAYMENT INFO', 280, infoY);
    doc.fillColor('#1a1a1a').fontSize(9).font('Helvetica-Bold').text(payment.method?.toUpperCase() || 'ONLINE', 280, infoY + 13);
    doc.fillColor('#555555').fontSize(7).font('Helvetica');
    doc.text(`Payment ID: ${payment.razorpayPaymentId}`, 280, infoY + 28);
    doc.text(`Order #: ${order.orderNumber}`, 280, infoY + 40);
    if (order.table?.tableNumber) doc.text(`Table: ${order.table.tableNumber}`, 280, infoY + 52);

    // QR code (right side)
    if (payment.qrCode) {
      const qrBase64 = payment.qrCode.replace(/^data:image\/png;base64,/, '');
      const qrBuf    = Buffer.from(qrBase64, 'base64');
      doc.image(qrBuf, 460, infoY, { width: 85 });
      doc.fillColor('#9ca3af').fontSize(6).text('Scan for order ref', 460, infoY + 88, { width: 85, align: 'center' });
    }

    // ── Section divider ───────────────────────────────────────────────────────
    const divY = infoY + 70;
    doc.moveTo(50, divY).lineTo(545, divY).strokeColor('#e5e7eb').lineWidth(1).stroke();

    // ── Items table ───────────────────────────────────────────────────────────
    const tblY = divY + 12;
    doc.rect(50, tblY, 495, 22).fill('#f9fafb');
    doc.fillColor('#6b7280').fontSize(8).font('Helvetica-Bold');
    doc.text('ITEM',        60,  tblY + 7);
    doc.text('CATEGORY',   270,  tblY + 7, { width: 80 });
    doc.text('QTY',        350,  tblY + 7, { width: 40, align: 'center' });
    doc.text('RATE',       392,  tblY + 7, { width: 65, align: 'right' });
    doc.text('AMOUNT',     460,  tblY + 7, { width: 80, align: 'right' });

    let rowY = tblY + 30;
    doc.fillColor('#1a1a1a').font('Helvetica').fontSize(9);

    const items = order.items || [];
    for (const item of items) {
      if (rowY > 680) { doc.addPage(); rowY = 60; }
      const name = item.menuItem?.name || item.name || 'Item';
      const cat  = item.menuItem?.category || '—';
      doc.text(name,                  60,  rowY, { width: 200 });
      doc.fillColor('#9ca3af').fontSize(8).text(cat, 270, rowY, { width: 75 });
      doc.fillColor('#1a1a1a').fontSize(9);
      doc.text(String(item.quantity), 350, rowY, { width: 40,  align: 'center' });
      doc.text(`₹${item.price.toFixed(2)}`,    392, rowY, { width: 65,  align: 'right' });
      doc.text(`₹${item.subtotal.toFixed(2)}`, 460, rowY, { width: 80,  align: 'right' });
      rowY += 19;
      doc.moveTo(50, rowY - 4).lineTo(545, rowY - 4).strokeColor('#f3f4f6').lineWidth(0.5).stroke();
    }

    rowY += 8;

    // ── Totals block ──────────────────────────────────────────────────────────
    doc.moveTo(50, rowY).lineTo(545, rowY).strokeColor('#e5e7eb').lineWidth(1).stroke();
    rowY += 12;

    const tX  = 340;
    const tW  = 200;

    const tRow = (label, val, bold = false, orange = false) => {
      if (orange) {
        doc.rect(tX - 8, rowY - 4, tW + 12, 22).fill('#ea580c');
        doc.fillColor('#ffffff');
      } else {
        doc.fillColor(bold ? '#1a1a1a' : '#6b7280');
      }
      doc.fontSize(orange ? 11 : 9).font(bold || orange ? 'Helvetica-Bold' : 'Helvetica');
      doc.text(label, tX, rowY, { width: 110 });
      doc.text(val,   tX + 110, rowY, { width: 80, align: 'right' });
      rowY += 22;
    };

    const sub = order.subtotal || items.reduce((s, i) => s + i.subtotal, 0);
    const gst = order.gst || parseFloat((sub * 0.18).toFixed(2));
    const dis = order.discount || 0;

    tRow('Subtotal',                          `₹${sub.toFixed(2)}`);
    tRow(`GST (18%)`,                         `₹${gst.toFixed(2)}`);
    if (dis > 0) tRow('Discount',             `-₹${dis.toFixed(2)}`);
    tRow('TOTAL PAID',                        `₹${payment.amountRupees.toFixed(2)}`, true, true);

    rowY += 16;

    // ── Loyalty points note ───────────────────────────────────────────────────
    const pts = Math.floor(payment.amountRupees / 10);
    doc.fillColor('#059669').fontSize(8).font('Helvetica')
      .text(`🎉 You earned ${pts} loyalty point${pts !== 1 ? 's' : ''} on this order!`, 50, rowY, { align: 'center', width: 495 });
    rowY += 20;

    // ── Footer ────────────────────────────────────────────────────────────────
    doc.moveTo(50, rowY).lineTo(545, rowY).strokeColor('#e5e7eb').lineWidth(1).stroke();
    rowY += 14;
    doc.fillColor('#ea580c').fontSize(12).font('Helvetica-Bold')
      .text('Thank you for dining with DineFlow!', 50, rowY, { align: 'center', width: 495 });
    rowY += 18;
    doc.fillColor('#9ca3af').fontSize(7).font('Helvetica')
      .text('This is a system-generated invoice. For queries: support@dineflow.com', 50, rowY, { align: 'center', width: 495 });
    rowY += 10;
    doc.text(`Payment verified via Razorpay · Transaction ID: ${payment.razorpayPaymentId}`, 50, rowY, { align: 'center', width: 495 });

    doc.end();
  } catch (e) { next(e); }
};

// ─── GET /api/payment/all (admin) ─────────────────────────────────────────────
const getAllPayments = async (req, res, next) => {
  try {
    const { page = 1, limit = 20, status } = req.query;
    const filter = {};
    if (status) filter.status = status;
    const skip = (parseInt(page) - 1) * parseInt(limit);
    const [payments, total] = await Promise.all([
      Payment.find(filter)
        .populate('order',    'orderNumber total items')
        .populate('customer', 'name email')
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(parseInt(limit)),
      Payment.countDocuments(filter),
    ]);
    res.json({ success: true, data: { payments, pagination: { total, page: parseInt(page), pages: Math.ceil(total / parseInt(limit)) } } });
  } catch (e) { next(e); }
};

// ─── POST /api/payment/webhook (Razorpay webhook — optional but recommended) ──
const webhook = async (req, res, next) => {
  try {
    const signature = req.headers['x-razorpay-signature'];
    const body      = JSON.stringify(req.body);
    const expected  = crypto
      .createHmac('sha256', process.env.RAZORPAY_WEBHOOK_SECRET || process.env.RAZORPAY_SECRET)
      .update(body)
      .digest('hex');

    if (signature !== expected) {
      return res.status(400).json({ success: false, message: 'Invalid webhook signature.' });
    }

    const event   = req.body.event;
    const payload = req.body.payload?.payment?.entity;

    if (event === 'payment.captured') {
      await Payment.findOneAndUpdate(
        { razorpayOrderId: payload.order_id },
        { status: 'paid', razorpayPaymentId: payload.id, paidAt: new Date(), method: payload.method }
      );
    } else if (event === 'payment.failed') {
      await Payment.findOneAndUpdate(
        { razorpayOrderId: payload.order_id },
        { status: 'failed', failedAt: new Date(), failureReason: payload.error_description }
      );
    }

    res.json({ received: true });
  } catch (e) { next(e); }
};

module.exports = {
  createOrder,
  verifyPayment,
  getPaymentByOrder,
  downloadInvoice,
  getAllPayments,
  webhook,
};
EOF
ok "payment.controller.js created"

# ─────────────────────────────────────────────────────────────
# 6. Payment Routes
# ─────────────────────────────────────────────────────────────
log "Creating payment routes..."
cat > "$ROOT/backend/routes/payment.routes.js" << 'EOF'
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
EOF
ok "payment.routes.js created"

# ─────────────────────────────────────────────────────────────
# 7. Patch server.js to add payment route
# ─────────────────────────────────────────────────────────────
log "Patching server.js to register payment routes..."
# Add payment route line after existing routes
if grep -q "payment.routes" "$ROOT/backend/server.js"; then
  warn "Payment route already registered in server.js"
else
  sed -i "s|app.get('/api/health'|app.use('/api/payment', require('./routes/payment.routes'));\napp.get('/api/health'|" "$ROOT/backend/server.js"
  ok "Payment route registered in server.js"
fi

# ─────────────────────────────────────────────────────────────
# 8. Frontend: Razorpay hook
# ─────────────────────────────────────────────────────────────
log "Creating React hooks and components..."
mkdir -p "$ROOT/frontend/src/hooks"
mkdir -p "$ROOT/frontend/src/components/payment"
mkdir -p "$ROOT/frontend/src/pages/customer"

cat > "$ROOT/frontend/src/hooks/useRazorpay.js" << 'EOF'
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
EOF
ok "useRazorpay.js hook created"

# ─────────────────────────────────────────────────────────────
# 9. Frontend: Payment API
# ─────────────────────────────────────────────────────────────
cat >> "$ROOT/frontend/src/api/index.js" << 'EOF'

// ── Payment API ───────────────────────────────────────────────────────────────
export const paymentApi = {
  createOrder:    (orderId) => api.post('/payment/create-order', { orderId }),
  verify:         (data)    => api.post('/payment/verify', data),
  getByOrder:     (orderId) => api.get(`/payment/${orderId}`),
  downloadInvoice:(orderId) => api.get(`/payment/invoice/${orderId}`, { responseType: 'blob' }),
  getAll:         (params)  => api.get('/payment/all', { params }),
};
EOF
ok "paymentApi added to api/index.js"

# ─────────────────────────────────────────────────────────────
# 10. Frontend: PaymentButton component
# ─────────────────────────────────────────────────────────────
cat > "$ROOT/frontend/src/components/payment/PaymentButton.jsx" << 'EOF'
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
EOF
ok "PaymentButton.jsx created"

# ─────────────────────────────────────────────────────────────
# 11. Frontend: PaymentStatus component
# ─────────────────────────────────────────────────────────────
cat > "$ROOT/frontend/src/components/payment/PaymentStatus.jsx" << 'EOF'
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
EOF
ok "PaymentStatus.jsx created"

# ─────────────────────────────────────────────────────────────
# 12. Frontend: Full Checkout page
# ─────────────────────────────────────────────────────────────
cat > "$ROOT/frontend/src/pages/customer/Checkout.jsx" << 'EOF'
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
EOF
ok "Checkout.jsx page created"

# ─────────────────────────────────────────────────────────────
# 13. Frontend: Admin Payments page
# ─────────────────────────────────────────────────────────────
cat > "$ROOT/frontend/src/pages/admin/Payments.jsx" << 'EOF'
import React, { useEffect, useState } from 'react';
import { Download, RefreshCw, CreditCard } from 'lucide-react';
import { paymentApi } from '../../api';
import { Button, StatusBadge } from '../../components/ui';
import { formatCurrency, formatDateTime } from '../../utils/error';
import toast from 'react-hot-toast';

export default function PaymentsPage() {
  const [payments, setPayments] = useState([]);
  const [loading, setLoading]   = useState(true);
  const [filter, setFilter]     = useState('');

  const load = async () => {
    setLoading(true);
    try {
      const r = await paymentApi.getAll({ status: filter, limit: 50 });
      setPayments(r.data.data.payments);
    } finally { setLoading(false); }
  };

  useEffect(() => { load(); }, [filter]);

  const downloadInvoice = async (orderId, invoiceNumber) => {
    try {
      const res  = await paymentApi.downloadInvoice(orderId);
      const url  = URL.createObjectURL(new Blob([res.data], { type: 'application/pdf' }));
      const link = document.createElement('a');
      link.href = url; link.download = `DineFlow-${invoiceNumber || orderId}.pdf`; link.click();
      URL.revokeObjectURL(url);
    } catch { toast.error('Download failed'); }
  };

  const total = payments.filter(p => p.status === 'paid').reduce((s, p) => s + p.amountRupees, 0);

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-2xl font-display font-bold text-stone-900">Payments</h1>
          <p className="text-stone-500 text-sm">{payments.length} transactions</p>
        </div>
        <Button variant="secondary" size="sm" onClick={load}><RefreshCw className="w-4 h-4"/>Refresh</Button>
      </div>

      {/* Summary */}
      <div className="grid grid-cols-3 gap-4">
        <div className="card p-4"><p className="text-xs text-stone-500">Total collected</p><p className="text-xl font-bold text-green-600 mt-1">{formatCurrency(total)}</p></div>
        <div className="card p-4"><p className="text-xs text-stone-500">Paid orders</p><p className="text-xl font-bold text-stone-900 mt-1">{payments.filter(p=>p.status==='paid').length}</p></div>
        <div className="card p-4"><p className="text-xs text-stone-500">Failed payments</p><p className="text-xl font-bold text-red-600 mt-1">{payments.filter(p=>p.status==='failed').length}</p></div>
      </div>

      {/* Filter */}
      <div className="flex gap-2">
        {['','paid','failed','created','pending'].map(s => (
          <button key={s} onClick={() => setFilter(s)}
            className={`px-3 py-1.5 rounded-xl text-xs font-medium transition-all ${filter===s?'bg-brand-600 text-white':'bg-stone-100 text-stone-600 hover:bg-stone-200'}`}>
            {s || 'All'}
          </button>
        ))}
      </div>

      {loading
        ? <div className="flex justify-center py-16"><div className="w-8 h-8 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin"/></div>
        : (
          <div className="card overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-sm">
                <thead>
                  <tr className="bg-stone-50 border-b border-stone-100">
                    {['Invoice #','Order','Customer','Amount','Method','Status','Date','Actions'].map(h=>
                      <th key={h} className="text-left px-4 py-3 text-xs font-semibold text-stone-500 uppercase whitespace-nowrap">{h}</th>
                    )}
                  </tr>
                </thead>
                <tbody className="divide-y divide-stone-50">
                  {payments.length === 0
                    ? <tr><td colSpan={8} className="px-4 py-12 text-center text-stone-400">No payments found</td></tr>
                    : payments.map(p => (
                      <tr key={p._id} className="hover:bg-stone-50 transition-colors">
                        <td className="px-4 py-3 font-medium text-stone-900 whitespace-nowrap">{p.invoiceNumber || '—'}</td>
                        <td className="px-4 py-3 text-stone-500 whitespace-nowrap">{p.order?.orderNumber || '—'}</td>
                        <td className="px-4 py-3 text-stone-500">{p.customer?.name || 'Guest'}</td>
                        <td className="px-4 py-3 font-semibold">{formatCurrency(p.amountRupees)}</td>
                        <td className="px-4 py-3">
                          <span className="bg-stone-100 text-stone-600 text-xs px-2 py-0.5 rounded-full capitalize">{p.method || 'online'}</span>
                        </td>
                        <td className="px-4 py-3">
                          <span className={`text-xs font-semibold px-2.5 py-1 rounded-full ${p.status==='paid'?'bg-green-100 text-green-700':p.status==='failed'?'bg-red-100 text-red-700':'bg-yellow-100 text-yellow-700'}`}>
                            {p.status}
                          </span>
                        </td>
                        <td className="px-4 py-3 text-stone-400 text-xs whitespace-nowrap">{formatDateTime(p.createdAt)}</td>
                        <td className="px-4 py-3">
                          {p.status === 'paid' && (
                            <button onClick={() => downloadInvoice(p.order?._id || p.order, p.invoiceNumber)}
                              className="p-1.5 hover:bg-brand-50 rounded-lg text-brand-600" title="Download Invoice">
                              <Download className="w-3.5 h-3.5"/>
                            </button>
                          )}
                        </td>
                      </tr>
                    ))
                  }
                </tbody>
              </table>
            </div>
          </div>
        )}
    </div>
  );
}
EOF
ok "Payments admin page created"

# ─────────────────────────────────────────────────────────────
# 14. Patch App.jsx to add new routes
# ─────────────────────────────────────────────────────────────
log "Adding Checkout and Payments routes to App.jsx..."
# We'll append a patch note — user needs to add these routes manually
cat > "$ROOT/frontend/src/PAYMENT_ROUTES_PATCH.md" << 'EOF'
# Add these imports and routes to your App.jsx

## 1. Add imports (top of App.jsx):
```js
const CheckoutPage  = lazy(() => import('./pages/customer/Checkout'));
const PaymentsPage  = lazy(() => import('./pages/admin/Payments'));
```

## 2. Add routes inside <Routes>:
```jsx
{/* Customer checkout */}
<Route path="/checkout/:orderId" element={P(CheckoutPage, ['customer', 'staff', 'admin'])} />

{/* Admin payments */}
<Route path="/payments" element={P(PaymentsPage, ['admin'])} />
```

## 3. Add "Payments" to AppLayout.jsx NAV array:
```js
{ label:'Payments', icon:<CreditCard className="w-4 h-4"/>, to:'/payments', roles:['admin'] },
```
Import CreditCard from lucide-react in AppLayout.jsx.

## 4. Add "Pay Now" button to MyOrders.jsx:
In the order card, add:
```jsx
import { useNavigate } from 'react-router-dom';
// inside the order map:
{!o.isPaid && o.status !== 'Cancelled' && (
  <button onClick={() => navigate(`/checkout/${o._id}`)}
    className="flex items-center gap-1.5 px-3 py-1.5 bg-brand-600 text-white rounded-lg text-xs font-semibold hover:bg-brand-700 transition-colors">
    <CreditCard className="w-3.5 h-3.5"/>Pay Now
  </button>
)}
```

## 5. Add VITE_RAZORPAY_KEY_ID to frontend/.env:
```
VITE_RAZORPAY_KEY_ID=rzp_test_REPLACE_WITH_YOUR_KEY_ID
```
EOF
ok "Route patch instructions saved"

# ─────────────────────────────────────────────────────────────
# 15. Auto-patch App.jsx
# ─────────────────────────────────────────────────────────────
log "Auto-patching App.jsx with payment routes..."
APPJSX="$ROOT/frontend/src/App.jsx"

if ! grep -q "CheckoutPage" "$APPJSX" 2>/dev/null; then
  # Add lazy imports
  sed -i "s|const MyOrdersPage.*|const MyOrdersPage      = lazy(() => import('./pages/customer/MyOrders'));\nconst CheckoutPage      = lazy(() => import('./pages/customer/Checkout'));\nconst PaymentsPage      = lazy(() => import('./pages/admin/Payments'));|" "$APPJSX"

  # Add routes before 404
  sed -i "s|{/\* 404 \*/}|{/* Payment */}\n            <Route path=\"/checkout/:orderId\" element={P(CheckoutPage, ['customer','staff','admin'])} />\n            <Route path=\"/payments\" element={P(PaymentsPage, ['admin'])} />\n\n            {/* 404 */}|" "$APPJSX"

  ok "App.jsx patched with payment routes"
else
  warn "App.jsx already has payment routes"
fi

# ─────────────────────────────────────────────────────────────
# 16. Auto-patch AppLayout.jsx — add Payments nav item
# ─────────────────────────────────────────────────────────────
LAYOUT="$ROOT/frontend/src/components/layout/AppLayout.jsx"
if ! grep -q "Payments" "$LAYOUT" 2>/dev/null; then
  # Add CreditCard to imports
  sed -i "s|import { ChefHat,|import { ChefHat, CreditCard,|" "$LAYOUT"
  # Add nav item before closing bracket
  sed -i "s|{ label:'Users',.*roles:\['admin'\] },|{ label:'Users',     icon:<Shield         className=\"w-4 h-4\"/>, to:'/users',    roles:['admin'] },\n  { label:'Payments',  icon:<CreditCard     className=\"w-4 h-4\"/>, to:'/payments', roles:['admin'] },|" "$LAYOUT"
  ok "Payments added to sidebar nav"
else
  warn "Payments nav item already exists"
fi

# ─────────────────────────────────────────────────────────────
# 17. Auto-patch MyOrders.jsx — add Pay Now button
# ─────────────────────────────────────────────────────────────
MYORDERS="$ROOT/frontend/src/pages/customer/MyOrders.jsx"
if [ -f "$MYORDERS" ] && ! grep -q "checkout" "$MYORDERS" 2>/dev/null; then
  # Patch: replace the cancel button section to add Pay Now
  python3 - "$MYORDERS" << 'PYEOF'
import sys, re
with open(sys.argv[1], 'r') as f:
    content = f.read()

old = """                    {o.status === 'Pending' && (
                      <Button variant="danger" size="sm" onClick={e => { e.stopPropagation(); cancel(o._id); }}>Cancel</Button>
                    )}"""

new = """                    <div className="flex items-center gap-2">
                      {!o.isPaid && !['Cancelled','Completed'].includes(o.status) && (
                        <button onClick={e => { e.stopPropagation(); window.location.href=`/checkout/${o._id}`; }}
                          className="flex items-center gap-1.5 px-3 py-1.5 bg-brand-600 text-white rounded-lg text-xs font-semibold hover:bg-brand-700 transition-colors">
                          💳 Pay Now
                        </button>
                      )}
                      {o.status === 'Pending' && (
                        <Button variant="danger" size="sm" onClick={e => { e.stopPropagation(); cancel(o._id); }}>Cancel</Button>
                      )}
                    </div>"""

content = content.replace(old, new)
with open(sys.argv[1], 'w') as f:
    f.write(content)
print("Patched")
PYEOF
  ok "Pay Now button added to MyOrders.jsx"
fi

# ─────────────────────────────────────────────────────────────
# 18. Frontend .env
# ─────────────────────────────────────────────────────────────
FENV="$ROOT/frontend/.env"
if [ ! -f "$FENV" ] || ! grep -q "RAZORPAY" "$FENV"; then
  echo "" >> "$FENV"
  echo "# Razorpay (public key only — safe to expose)" >> "$FENV"
  echo "VITE_RAZORPAY_KEY_ID=rzp_test_REPLACE_WITH_YOUR_KEY_ID" >> "$FENV"
  ok "VITE_RAZORPAY_KEY_ID added to frontend/.env"
fi

echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║  ✅  Razorpay Payment Integration Complete!                   ║${NC}"
echo -e "${BOLD}╠══════════════════════════════════════════════════════════════╣${NC}"
echo -e "║                                                              ║"
echo -e "║  Files created:                                              ║"
echo -e "║  ✔ backend/models/payment.model.js                          ║"
echo -e "║  ✔ backend/config/razorpay.js                               ║"
echo -e "║  ✔ backend/controllers/payment.controller.js                ║"
echo -e "║  ✔ backend/routes/payment.routes.js                         ║"
echo -e "║  ✔ frontend/src/hooks/useRazorpay.js                        ║"
echo -e "║  ✔ frontend/src/components/payment/PaymentButton.jsx        ║"
echo -e "║  ✔ frontend/src/components/payment/PaymentStatus.jsx        ║"
echo -e "║  ✔ frontend/src/pages/customer/Checkout.jsx                 ║"
echo -e "║  ✔ frontend/src/pages/admin/Payments.jsx                    ║"
echo -e "║                                                              ║"
echo -e "║  API Endpoints:                                              ║"
echo -e "║  POST /api/payment/create-order                             ║"
echo -e "║  POST /api/payment/verify                                   ║"
echo -e "║  GET  /api/payment/:orderId                                  ║"
echo -e "║  GET  /api/payment/invoice/:orderId  (PDF download)         ║"
echo -e "║  GET  /api/payment/all               (admin)                ║"
echo -e "║  POST /api/payment/webhook           (Razorpay webhook)     ║"
echo -e "║                                                              ║"
echo -e "${BOLD}╠══════════════════════════════════════════════════════════════╣${NC}"
echo -e "║  ${YELLOW}REQUIRED: Add your Razorpay keys:${NC}                           ║"
echo -e "║                                                              ║"
echo -e "║  1. backend/.env:                                           ║"
echo -e "║     RAZORPAY_KEY_ID=rzp_test_xxxxxxxxxxxx                   ║"
echo -e "║     RAZORPAY_SECRET=xxxxxxxxxxxxxxxxxxxxxxxx                ║"
echo -e "║                                                              ║"
echo -e "║  2. frontend/.env:                                          ║"
echo -e "║     VITE_RAZORPAY_KEY_ID=rzp_test_xxxxxxxxxxxx              ║"
echo -e "║                                                              ║"
echo -e "║  Get keys: https://dashboard.razorpay.com/app/keys          ║"
echo -e "║                                                              ║"
echo -e "${BOLD}╠══════════════════════════════════════════════════════════════╣${NC}"
echo -e "║  Restart backend:  cd backend && npm run dev                ║"
echo -e "║  Frontend hot-reloads automatically.                        ║"
echo -e "${BOLD}╚══════════════════════════════════════════════════════════════╝${NC}"
echo ""
