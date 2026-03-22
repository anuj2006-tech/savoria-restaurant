const User = require('../models/user.model');
module.exports = {
  getAll: async (req, res, next) => {
    try {
      const { page=1, limit=20, role, search } = req.query;
      const filter = {};
      if (role) filter.role = role;
      if (search) filter.$or = [{ name:{$regex:search,$options:'i'} },{ email:{$regex:search,$options:'i'} }];
      const skip = (parseInt(page)-1)*parseInt(limit);
      const [users, total] = await Promise.all([User.find(filter).sort({createdAt:-1}).skip(skip).limit(parseInt(limit)), User.countDocuments(filter)]);
      res.json({ success:true, data:{ users, pagination:{ total, page:parseInt(page), pages:Math.ceil(total/parseInt(limit)) } } });
    } catch(e) { next(e); }
  },
  getById: async (req, res, next) => {
    try { const u=await User.findById(req.params.id); if(!u) return res.status(404).json({success:false,message:'User not found.'}); res.json({success:true,data:{user:u}}); } catch(e){next(e);}
  },
  update: async (req, res, next) => {
    try { const u=await User.findByIdAndUpdate(req.params.id,req.body,{new:true,runValidators:true}); if(!u) return res.status(404).json({success:false,message:'Not found.'}); res.json({success:true,data:{user:u}}); } catch(e){next(e);}
  },
  deactivate: async (req, res, next) => {
    try {
      if (req.params.id===req.user._id.toString()) return res.status(400).json({success:false,message:'Cannot deactivate yourself.'});
      await User.findByIdAndUpdate(req.params.id,{isActive:false}); res.json({success:true,message:'User deactivated.'});
    } catch(e){next(e);}
  },
  getStats: async (req, res, next) => {
    try {
      const stats = await User.aggregate([{$group:{_id:'$role',count:{$sum:1},active:{$sum:{$cond:['$isActive',1,0]}}}}]);
      res.json({ success:true, data:{ stats: stats.reduce((a,s)=>({...a,[s._id]:{total:s.count,active:s.active}}),{}) } });
    } catch(e){next(e);}
  },
};
