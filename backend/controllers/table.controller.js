const Table = require('../models/table.model');
const QRCode = require('qrcode');
module.exports = {
  getAll: async (req, res, next) => {
    try {
      const { status } = req.query;
      const filter = status ? { status } : {};
      const tables = await Table.find(filter).populate('currentOrder','orderNumber status total').sort('tableNumber');
      res.json({ success:true, data:{ tables } });
    } catch(e) { next(e); }
  },
  create: async (req, res, next) => {
    try {
      const table = await Table.create(req.body);
      const qr = await QRCode.toDataURL(`${process.env.CLIENT_URL||'http://localhost:5173'}/menu?table=${table.tableNumber}`);
      table.qrCode = qr; await table.save();
      res.status(201).json({ success:true, data:{ table } });
    } catch(e) { next(e); }
  },
  update: async (req, res, next) => {
    try { const t=await Table.findByIdAndUpdate(req.params.id,req.body,{new:true,runValidators:true}); if(!t) return res.status(404).json({success:false,message:'Table not found.'}); res.json({success:true,data:{table:t}}); } catch(e){next(e);}
  },
  delete: async (req, res, next) => {
    try { await Table.findByIdAndDelete(req.params.id); res.json({success:true,message:'Table deleted.'}); } catch(e){next(e);}
  },
  updateStatus: async (req, res, next) => {
    try {
      const { status } = req.body;
      const t = await Table.findByIdAndUpdate(req.params.id, { status }, { new:true });
      if (!t) return res.status(404).json({ success:false, message:'Table not found.' });
      res.json({ success:true, data:{ table:t } });
    } catch(e) { next(e); }
  },
};
