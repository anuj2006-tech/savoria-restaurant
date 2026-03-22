#!/usr/bin/env bash
# ============================================================
#  Fix: Update DineFlow name in PDF invoice (backend)
#  Run from inside savoria-restaurant folder:
#  bash fix_pdf_name.sh
# ============================================================

if [ -f "backend/controllers/billing.controller.js" ]; then ROOT=".";
elif [ -f "../backend/controllers/billing.controller.js" ]; then ROOT="..";
else echo "❌ Run from inside savoria-restaurant folder."; exit 1; fi

echo "🔄 Updating PDF invoice branding to DineFlow..."

cat > "$ROOT/backend/controllers/billing.controller.js" << 'EOF'
const Bill  = require('../models/bill.model');
const Order = require('../models/order.model');
const User  = require('../models/user.model');
const PDFDocument = require('pdfkit');

module.exports = {
  generateBill: async (req, res, next) => {
    try {
      const { orderId, paymentMethod, discount = 0 } = req.body;
      const order = await Order.findById(orderId)
        .populate('customer', 'name email phone loyaltyPoints')
        .populate('table', 'tableNumber');
      if (!order) return res.status(404).json({ success: false, message: 'Order not found.' });
      if (order.isPaid) return res.status(400).json({ success: false, message: 'Order already billed.' });

      const subtotal  = order.subtotal;
      const gstRate   = parseFloat(process.env.GST_RATE) || 0.18;
      const gstAmount = parseFloat((subtotal * gstRate).toFixed(2));
      const total     = parseFloat((subtotal + gstAmount - discount).toFixed(2));

      const bill = await Bill.create({
        order: orderId, customer: order.customer?._id,
        items: order.items.map(i => ({ name: i.name, quantity: i.quantity, price: i.price, subtotal: i.subtotal })),
        subtotal, gstRate, gstAmount, discount, total,
        paymentMethod, isPaid: true, paidAt: new Date(),
      });

      order.isPaid = true;
      order.status = 'Completed';
      order.paymentMethod = paymentMethod;
      order.statusHistory.push({ status: 'Completed', updatedBy: req.user._id });
      await order.save();

      if (order.customer) {
        const pts = Math.floor(total / 10);
        await User.findByIdAndUpdate(order.customer._id, { $inc: { loyaltyPoints: pts, totalSpend: total } });
      }

      res.status(201).json({ success: true, data: { bill } });
    } catch (e) { next(e); }
  },

  getAll: async (req, res, next) => {
    try {
      const { page = 1, limit = 20, date } = req.query;
      const filter = {};
      if (date) {
        const d = new Date(date);
        filter.createdAt = { $gte: d, $lt: new Date(d.getTime() + 86400000) };
      }
      const skip = (parseInt(page) - 1) * parseInt(limit);
      const [bills, total] = await Promise.all([
        Bill.find(filter)
          .populate('customer', 'name email')
          .populate('order', 'orderNumber table')
          .sort({ createdAt: -1 }).skip(skip).limit(parseInt(limit)),
        Bill.countDocuments(filter),
      ]);
      res.json({ success: true, data: { bills, pagination: { total, page: parseInt(page), pages: Math.ceil(total / parseInt(limit)) } } });
    } catch (e) { next(e); }
  },

  getById: async (req, res, next) => {
    try {
      const bill = await Bill.findById(req.params.id)
        .populate('order', 'orderNumber table')
        .populate('customer', 'name email phone');
      if (!bill) return res.status(404).json({ success: false, message: 'Bill not found.' });
      res.json({ success: true, data: { bill } });
    } catch (e) { next(e); }
  },

  downloadPDF: async (req, res, next) => {
    try {
      const bill = await Bill.findById(req.params.id)
        .populate('customer', 'name email phone')
        .populate('order', 'orderNumber tableNumber');
      if (!bill) return res.status(404).json({ success: false, message: 'Bill not found.' });

      const doc = new PDFDocument({ margin: 50, size: 'A4' });
      res.setHeader('Content-Type', 'application/pdf');
      res.setHeader('Content-Disposition', `attachment; filename=invoice-${bill.billNumber}.pdf`);
      doc.pipe(res);

      // ── Header ──────────────────────────────────────────────────
      doc.rect(0, 0, 595, 110).fill('#ea580c');
      doc.fillColor('#ffffff').fontSize(28).font('Helvetica-Bold').text('DineFlow', 50, 30);
      doc.fontSize(11).font('Helvetica').text('Restaurant Management System', 50, 65);
      doc.fontSize(9).text('123 Food Street, Mumbai, MH 400001  |  Tel: +91 98765 43210', 50, 83);

      // ── Invoice label ────────────────────────────────────────────
      doc.fillColor('#1a1a1a');
      doc.roundedRect(400, 20, 145, 75, 8).fill('#c2410c');
      doc.fillColor('#ffffff').fontSize(9).font('Helvetica').text('INVOICE', 415, 30);
      doc.fontSize(11).font('Helvetica-Bold').text(bill.billNumber, 415, 44, { width: 120 });
      doc.fontSize(8).font('Helvetica').text(new Date(bill.createdAt).toLocaleDateString('en-IN', { day: '2-digit', month: 'short', year: 'numeric' }), 415, 65);
      doc.text(new Date(bill.createdAt).toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' }), 415, 79);

      doc.moveDown(4);

      // ── Bill To section ──────────────────────────────────────────
      const infoY = 130;
      doc.fillColor('#ea580c').fontSize(8).font('Helvetica-Bold').text('BILL TO', 50, infoY);
      doc.fillColor('#1a1a1a').fontSize(10).font('Helvetica-Bold').text(bill.customer?.name || 'Walk-in Customer', 50, infoY + 14);
      if (bill.customer?.email) doc.fontSize(8).font('Helvetica').fillColor('#555').text(bill.customer.email, 50, infoY + 28);
      if (bill.customer?.phone) doc.text(bill.customer.phone, 50, infoY + 40);

      doc.fillColor('#ea580c').fontSize(8).font('Helvetica-Bold').text('PAYMENT METHOD', 300, infoY);
      doc.fillColor('#1a1a1a').fontSize(10).font('Helvetica-Bold').text(bill.paymentMethod, 300, infoY + 14);

      doc.fillColor('#ea580c').fontSize(8).font('Helvetica-Bold').text('GST NUMBER', 420, infoY);
      doc.fillColor('#555').fontSize(8).font('Helvetica').text('27ABCDE1234F1Z5', 420, infoY + 14);

      // ── Divider ──────────────────────────────────────────────────
      doc.moveTo(50, infoY + 58).lineTo(545, infoY + 58).strokeColor('#e5e7eb').lineWidth(1).stroke();

      // ── Items table header ───────────────────────────────────────
      const tableY = infoY + 68;
      doc.rect(50, tableY, 495, 24).fill('#f9fafb');
      doc.fillColor('#6b7280').fontSize(8).font('Helvetica-Bold');
      doc.text('ITEM', 60, tableY + 8);
      doc.text('QTY', 310, tableY + 8, { width: 50, align: 'center' });
      doc.text('UNIT PRICE', 365, tableY + 8, { width: 80, align: 'right' });
      doc.text('AMOUNT', 450, tableY + 8, { width: 85, align: 'right' });

      // ── Items rows ───────────────────────────────────────────────
      let rowY = tableY + 32;
      doc.fillColor('#1a1a1a').font('Helvetica').fontSize(9);

      for (const item of bill.items) {
        if (rowY > 680) { doc.addPage(); rowY = 50; }

        doc.text(item.name, 60, rowY, { width: 240 });
        doc.text(String(item.quantity), 310, rowY, { width: 50, align: 'center' });
        doc.text(`₹${item.price.toFixed(2)}`, 365, rowY, { width: 80, align: 'right' });
        doc.text(`₹${item.subtotal.toFixed(2)}`, 450, rowY, { width: 85, align: 'right' });

        rowY += 20;
        doc.moveTo(50, rowY - 4).lineTo(545, rowY - 4).strokeColor('#f3f4f6').lineWidth(0.5).stroke();
      }

      rowY += 10;

      // ── Totals section ───────────────────────────────────────────
      const totalsX = 340;
      const totalsW = 205;

      const drawTotalRow = (label, value, bold = false, highlight = false) => {
        if (highlight) {
          doc.rect(totalsX - 10, rowY - 4, totalsW + 10, 22).fill('#ea580c');
          doc.fillColor('#ffffff');
        } else {
          doc.fillColor(bold ? '#1a1a1a' : '#6b7280');
        }
        doc.fontSize(bold ? 10 : 9).font(bold ? 'Helvetica-Bold' : 'Helvetica');
        doc.text(label, totalsX, rowY, { width: 100 });
        doc.text(value, totalsX + 100, rowY, { width: 95, align: 'right' });
        rowY += 22;
      };

      doc.moveTo(50, rowY).lineTo(545, rowY).strokeColor('#e5e7eb').lineWidth(1).stroke();
      rowY += 12;

      drawTotalRow('Subtotal', `₹${bill.subtotal.toFixed(2)}`);
      drawTotalRow(`GST (${(bill.gstRate * 100).toFixed(0)}%)`, `₹${bill.gstAmount.toFixed(2)}`);
      if (bill.discount > 0) drawTotalRow('Discount', `-₹${bill.discount.toFixed(2)}`);
      drawTotalRow('TOTAL AMOUNT', `₹${bill.total.toFixed(2)}`, true, true);

      rowY += 20;

      // ── Footer ───────────────────────────────────────────────────
      doc.moveTo(50, rowY).lineTo(545, rowY).strokeColor('#e5e7eb').lineWidth(1).stroke();
      rowY += 16;
      doc.fillColor('#ea580c').fontSize(11).font('Helvetica-Bold').text('Thank you for dining with DineFlow!', 50, rowY, { align: 'center', width: 495 });
      rowY += 18;
      doc.fillColor('#9ca3af').fontSize(8).font('Helvetica').text('Please visit us again. For queries: support@dineflow.com', 50, rowY, { align: 'center', width: 495 });
      rowY += 12;
      doc.text('This is a computer-generated invoice and does not require a signature.', 50, rowY, { align: 'center', width: 495 });

      doc.end();
    } catch (e) { next(e); }
  },
};
EOF

echo ""
echo "✅ Done! PDF invoice now shows 'DineFlow' branding."
echo ""
echo "⚡ Restart your backend for changes to take effect:"
echo "   cd backend && npm run dev"
echo ""
echo "📄 The invoice now includes:"
echo "   • Orange header with DineFlow logo"
echo "   • Styled invoice number box"
echo "   • Bill To section with customer details"
echo "   • Itemized table with clean formatting"
echo "   • GST breakdown with highlighted total row"
echo "   • DineFlow footer with support email"
