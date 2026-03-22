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
