const Order = require('../models/order.model');
const Table = require('../models/table.model');
const MenuItem = require('../models/menuItem.model');
const Inventory = require('../models/inventory.model');

module.exports = {
  getAll: async (req, res, next) => {
    try {
      const { status, page=1, limit=20, date } = req.query;
      const filter = {};
      if (status) filter.status = status;
      if (date) { const d=new Date(date); filter.createdAt={ $gte:d, $lt:new Date(d.getTime()+86400000) }; }
      const skip = (parseInt(page)-1)*parseInt(limit);
      const [orders, total] = await Promise.all([
        Order.find(filter).populate('table','tableNumber').populate('customer','name email').populate('items.menuItem','name image').sort({createdAt:-1}).skip(skip).limit(parseInt(limit)),
        Order.countDocuments(filter),
      ]);
      res.json({ success:true, data:{ orders, pagination:{ total, page:parseInt(page), pages:Math.ceil(total/parseInt(limit)) } } });
    } catch(e) { next(e); }
  },
  getById: async (req, res, next) => {
    try {
      const order = await Order.findById(req.params.id).populate('table','tableNumber capacity').populate('customer','name email phone').populate('staff','name').populate('items.menuItem','name image category');
      if (!order) return res.status(404).json({ success:false, message:'Order not found.' });
      res.json({ success:true, data:{ order } });
    } catch(e) { next(e); }
  },
  create: async (req, res, next) => {
    try {
      const { tableId, items, orderType, notes, customerId, deliveryAddress } = req.body;
      const enrichedItems = await Promise.all(items.map(async (i) => {
        const menu = await MenuItem.findById(i.menuItemId);
        if (!menu||!menu.isAvailable) throw { statusCode:400, message:`Item ${i.menuItemId} not available.` };
        return { menuItem:menu._id, name:menu.name, quantity:i.quantity, price:menu.price, subtotal:menu.price*i.quantity, notes:i.notes };
      }));
      const order = await Order.create({
        table:tableId, items:enrichedItems, orderType:orderType||'Dine-in', notes,
        customer:customerId||req.user._id, staff:req.user._id,
        statusHistory:[{ status:'Pending', updatedBy:req.user._id }],
        deliveryAddress,
      });
      if (tableId) await Table.findByIdAndUpdate(tableId, { status:'Occupied', currentOrder:order._id });
      res.status(201).json({ success:true, data:{ order } });
    } catch(e) { next(e); }
  },
  updateStatus: async (req, res, next) => {
    try {
      const { status } = req.body;
      const order = await Order.findById(req.params.id);
      if (!order) return res.status(404).json({ success:false, message:'Order not found.' });
      order.status = status;
      order.statusHistory.push({ status, updatedBy:req.user._id });
      if (status==='Completed'||status==='Cancelled') {
        if (order.table) await Table.findByIdAndUpdate(order.table, { status:'Available', $unset:{currentOrder:1} });
      }
      await order.save();
      res.json({ success:true, data:{ order } });
    } catch(e) { next(e); }
  },
  addItems: async (req, res, next) => {
    try {
      const order = await Order.findById(req.params.id);
      if (!order||order.status==='Completed'||order.status==='Cancelled') return res.status(400).json({ success:false, message:'Cannot modify this order.' });
      const { items } = req.body;
      for (const i of items) {
        const menu = await MenuItem.findById(i.menuItemId);
        if (!menu) continue;
        order.items.push({ menuItem:menu._id, name:menu.name, quantity:i.quantity, price:menu.price, subtotal:menu.price*i.quantity });
      }
      await order.save();
      res.json({ success:true, data:{ order } });
    } catch(e) { next(e); }
  },
  cancel: async (req, res, next) => {
    try {
      const order = await Order.findById(req.params.id);
      if (!order) return res.status(404).json({ success:false, message:'Order not found.' });
      if (['Completed','Cancelled'].includes(order.status)) return res.status(400).json({ success:false, message:'Cannot cancel.' });
      order.status = 'Cancelled';
      order.statusHistory.push({ status:'Cancelled', updatedBy:req.user._id });
      if (order.table) await Table.findByIdAndUpdate(order.table, { status:'Available', $unset:{currentOrder:1} });
      await order.save();
      res.json({ success:true, data:{ order } });
    } catch(e) { next(e); }
  },
  getMyOrders: async (req, res, next) => {
    try {
      const orders = await Order.find({ customer:req.user._id }).populate('items.menuItem','name image').sort({createdAt:-1}).limit(20);
      res.json({ success:true, data:{ orders } });
    } catch(e) { next(e); }
  },
};
