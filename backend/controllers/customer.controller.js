const User  = require('../models/user.model');
const Order = require('../models/order.model');
const Bill  = require('../models/bill.model');

module.exports = {
  getAll: async (req, res, next) => {
    try {
      const { search, page=1, limit=20 } = req.query;
      const filter = { role:'customer' };
      if (search) filter.$or = [{ name:{$regex:search,$options:'i'} },{ email:{$regex:search,$options:'i'} }];
      const skip=(parseInt(page)-1)*parseInt(limit);
      const [customers,total] = await Promise.all([User.find(filter).sort({createdAt:-1}).skip(skip).limit(parseInt(limit)), User.countDocuments(filter)]);
      res.json({ success:true, data:{ customers, pagination:{ total, page:parseInt(page), pages:Math.ceil(total/parseInt(limit)) } } });
    } catch(e) { next(e); }
  },
  getById: async (req, res, next) => {
    try {
      const customer = await User.findById(req.params.id);
      if (!customer||customer.role!=='customer') return res.status(404).json({success:false,message:'Customer not found.'});
      const [orders, totalBills] = await Promise.all([
        Order.find({ customer:req.params.id }).sort({createdAt:-1}).limit(10).populate('items.menuItem','name'),
        Bill.aggregate([{ $match:{ customer:customer._id, isPaid:true } },{ $group:{ _id:null, total:{$sum:'$total'}, count:{$sum:1} } }]),
      ]);
      res.json({ success:true, data:{ customer, orders, stats:{ totalOrders:orders.length, totalSpend:totalBills[0]?.total||0 } } });
    } catch(e) { next(e); }
  },
  updateLoyalty: async (req, res, next) => {
    try {
      const { points, action='add' } = req.body;
      const inc = action==='deduct' ? -Math.abs(points) : Math.abs(points);
      const customer = await User.findByIdAndUpdate(req.params.id, { $inc:{ loyaltyPoints:inc } }, { new:true });
      if (!customer) return res.status(404).json({success:false,message:'Customer not found.'});
      res.json({ success:true, data:{ customer } });
    } catch(e) { next(e); }
  },
  applyDiscount: async (req, res, next) => {
    try {
      const { discountPercent } = req.body;
      const customer = await User.findByIdAndUpdate(req.params.id, { discountPercent }, { new:true });
      if (!customer) return res.status(404).json({success:false,message:'Customer not found.'});
      res.json({ success:true, data:{ customer } });
    } catch(e) { next(e); }
  },
};
