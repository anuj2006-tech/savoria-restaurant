const Inventory = require('../models/inventory.model');
module.exports = {
  getAll: async (req, res, next) => {
    try {
      const { category, lowStock } = req.query;
      const filter = {};
      if (category) filter.category = category;
      const items = await Inventory.find(filter).sort({ name:1 });
      const result = lowStock === 'true' ? items.filter(i=>i.quantity<=i.minStock) : items;
      res.json({ success:true, data:{ items:result, lowStockCount:items.filter(i=>i.quantity<=i.minStock).length } });
    } catch(e) { next(e); }
  },
  create: async (req, res, next) => {
    try { const item=await Inventory.create(req.body); res.status(201).json({ success:true, data:{ item } }); } catch(e){next(e);}
  },
  update: async (req, res, next) => {
    try {
      if (req.body.quantity !== undefined) req.body.lastRestocked = new Date();
      const item=await Inventory.findByIdAndUpdate(req.params.id,req.body,{new:true,runValidators:true});
      if(!item) return res.status(404).json({success:false,message:'Item not found.'});
      res.json({ success:true, data:{ item, isLowStock:item.quantity<=item.minStock } });
    } catch(e){next(e);}
  },
  delete: async (req, res, next) => {
    try { await Inventory.findByIdAndDelete(req.params.id); res.json({success:true,message:'Deleted.'}); } catch(e){next(e);}
  },
  restock: async (req, res, next) => {
    try {
      const { quantity } = req.body;
      const item = await Inventory.findByIdAndUpdate(req.params.id, { $inc:{quantity}, lastRestocked:new Date() }, {new:true});
      if(!item) return res.status(404).json({success:false,message:'Not found.'});
      res.json({ success:true, data:{ item } });
    } catch(e){next(e);}
  },
  getLowStock: async (req, res, next) => {
    try {
      const items = await Inventory.find({ $expr:{ $lte:['$quantity','$minStock'] } });
      res.json({ success:true, data:{ items, count:items.length } });
    } catch(e){next(e);}
  },
};
