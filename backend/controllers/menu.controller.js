const MenuItem = require('../models/menuItem.model');
const fs = require('fs');
module.exports = {
  getAll: async (req, res, next) => {
    try {
      const { category, available, search } = req.query;
      const filter = {};
      if (category) filter.category = category;
      if (available !== undefined) filter.isAvailable = available === 'true';
      if (search) filter.$or = [{ name:{$regex:search,$options:'i'} },{ description:{$regex:search,$options:'i'} }];
      const items = await MenuItem.find(filter).sort({ category:1, name:1 });
      res.json({ success:true, data:{ items } });
    } catch(e) { next(e); }
  },
  getById: async (req, res, next) => {
    try { const item=await MenuItem.findById(req.params.id); if(!item) return res.status(404).json({success:false,message:'Item not found.'}); res.json({success:true,data:{item}}); } catch(e){next(e);}
  },
  create: async (req, res, next) => {
    try {
      const data = { ...req.body };
      if (req.file) data.image = `/uploads/menu/${req.file.filename}`;
      const item = await MenuItem.create(data);
      res.status(201).json({ success:true, data:{ item } });
    } catch(e) { next(e); }
  },
  update: async (req, res, next) => {
    try {
      const data = { ...req.body };
      if (req.file) {
        const old = await MenuItem.findById(req.params.id);
        if (old?.image) { try { fs.unlinkSync(`.${old.image}`); } catch {} }
        data.image = `/uploads/menu/${req.file.filename}`;
      }
      const item = await MenuItem.findByIdAndUpdate(req.params.id, data, { new:true, runValidators:true });
      if (!item) return res.status(404).json({ success:false, message:'Item not found.' });
      res.json({ success:true, data:{ item } });
    } catch(e) { next(e); }
  },
  delete: async (req, res, next) => {
    try {
      const item = await MenuItem.findByIdAndDelete(req.params.id);
      if (!item) return res.status(404).json({ success:false, message:'Item not found.' });
      if (item.image) { try { fs.unlinkSync(`.${item.image}`); } catch {} }
      res.json({ success:true, message:'Item deleted.' });
    } catch(e) { next(e); }
  },
  toggleAvailability: async (req, res, next) => {
    try {
      const item = await MenuItem.findById(req.params.id);
      if (!item) return res.status(404).json({ success:false, message:'Item not found.' });
      item.isAvailable = !item.isAvailable;
      await item.save();
      res.json({ success:true, data:{ item } });
    } catch(e) { next(e); }
  },
};
