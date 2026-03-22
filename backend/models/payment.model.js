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
