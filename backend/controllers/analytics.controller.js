const Order = require('../models/order.model');
const Bill  = require('../models/bill.model');
const User  = require('../models/user.model');

module.exports = {
  getSummary: async (req, res, next) => {
    try {
      const today = new Date(); today.setHours(0,0,0,0);
      const weekAgo  = new Date(today); weekAgo.setDate(weekAgo.getDate()-7);
      const monthAgo = new Date(today); monthAgo.setDate(monthAgo.getDate()-30);

      const [todayBills, weekBills, monthBills, totalOrders, totalUsers] = await Promise.all([
        Bill.aggregate([{$match:{createdAt:{$gte:today},isPaid:true}},{$group:{_id:null,revenue:{$sum:'$total'},count:{$sum:1}}}]),
        Bill.aggregate([{$match:{createdAt:{$gte:weekAgo},isPaid:true}},{$group:{_id:null,revenue:{$sum:'$total'},count:{$sum:1}}}]),
        Bill.aggregate([{$match:{createdAt:{$gte:monthAgo},isPaid:true}},{$group:{_id:null,revenue:{$sum:'$total'},count:{$sum:1}}}]),
        Order.countDocuments(),
        User.countDocuments(),
      ]);

      res.json({ success:true, data:{
        today:    { revenue:todayBills[0]?.revenue||0,   orders:todayBills[0]?.count||0 },
        week:     { revenue:weekBills[0]?.revenue||0,    orders:weekBills[0]?.count||0  },
        month:    { revenue:monthBills[0]?.revenue||0,   orders:monthBills[0]?.count||0 },
        totalOrders, totalUsers,
      }});
    } catch(e) { next(e); }
  },

  getDailyRevenue: async (req, res, next) => {
    try {
      const days = parseInt(req.query.days)||30;
      const from = new Date(); from.setDate(from.getDate()-days); from.setHours(0,0,0,0);
      const data = await Bill.aggregate([
        { $match:{ createdAt:{ $gte:from }, isPaid:true } },
        { $group:{ _id:{ $dateToString:{ format:'%Y-%m-%d', date:'$createdAt' } }, revenue:{ $sum:'$total' }, count:{ $sum:1 } } },
        { $sort:{ _id:1 } },
      ]);
      res.json({ success:true, data:{ daily:data } });
    } catch(e) { next(e); }
  },

  getTopItems: async (req, res, next) => {
    try {
      const limit = parseInt(req.query.limit)||10;
      const data = await Order.aggregate([
        { $match:{ status:{ $in:['Completed','Served'] } } },
        { $unwind:'$items' },
        { $group:{ _id:'$items.menuItem', name:{ $first:'$items.name' }, totalQty:{ $sum:'$items.quantity' }, totalRevenue:{ $sum:'$items.subtotal' } } },
        { $sort:{ totalQty:-1 } },
        { $limit:limit },
      ]);
      res.json({ success:true, data:{ items:data } });
    } catch(e) { next(e); }
  },

  getOrdersByStatus: async (req, res, next) => {
    try {
      const data = await Order.aggregate([{ $group:{ _id:'$status', count:{ $sum:1 } } }]);
      res.json({ success:true, data:{ byStatus:data } });
    } catch(e) { next(e); }
  },

  getRevenueByCategory: async (req, res, next) => {
    try {
      const data = await Order.aggregate([
        { $match:{ status:{ $in:['Completed','Served'] } } },
        { $unwind:'$items' },
        { $lookup:{ from:'menuitems', localField:'items.menuItem', foreignField:'_id', as:'menu' } },
        { $unwind:'$menu' },
        { $group:{ _id:'$menu.category', revenue:{ $sum:'$items.subtotal' }, count:{ $sum:'$items.quantity' } } },
        { $sort:{ revenue:-1 } },
      ]);
      res.json({ success:true, data:{ byCategory:data } });
    } catch(e) { next(e); }
  },
};
