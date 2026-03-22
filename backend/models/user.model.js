const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const ROLES = { ADMIN:'admin', STAFF:'staff', CUSTOMER:'customer' };
const schema = new mongoose.Schema({
  name:             { type:String,  required:true, trim:true, minlength:2, maxlength:50 },
  email:            { type:String,  required:true, unique:true, lowercase:true, trim:true },
  password:         { type:String,  required:true, minlength:8, select:false },
  role:             { type:String,  enum:Object.values(ROLES), default:ROLES.CUSTOMER },
  phone:            { type:String },
  isActive:         { type:Boolean, default:true },
  refreshToken:     { type:String,  select:false },
  lastLogin:        { type:Date },
  loginAttempts:    { type:Number,  default:0 },
  lockUntil:        { type:Date },
  loyaltyPoints:    { type:Number,  default:0 },
  totalSpend:       { type:Number,  default:0 },
  discountPercent:  { type:Number,  default:0 },
  address:          { street:String, city:String, state:String, pincode:String },
  passwordChangedAt: Date,
}, { timestamps:true });
schema.virtual('isLocked').get(function(){ return !!(this.lockUntil && this.lockUntil > Date.now()); });
schema.pre('save', async function(next){
  if (!this.isModified('password')) return next();
  this.password = await bcrypt.hash(this.password, parseInt(process.env.BCRYPT_SALT_ROUNDS)||12);
  if (!this.isNew) this.passwordChangedAt = new Date(Date.now()-1000);
  next();
});
schema.methods.comparePassword      = function(p){ return bcrypt.compare(p, this.password); };
schema.methods.changedPasswordAfter = function(iat){ return this.passwordChangedAt && parseInt(this.passwordChangedAt.getTime()/1000) > iat; };
schema.methods.resetLoginAttempts   = function(){ return this.updateOne({ $set:{ loginAttempts:0, lastLogin:new Date() }, $unset:{ lockUntil:1 } }); };
schema.methods.incrementLoginAttempts = async function(){
  if (this.lockUntil && this.lockUntil < Date.now()) return this.updateOne({ $set:{loginAttempts:1}, $unset:{lockUntil:1} });
  const upd = { $inc:{ loginAttempts:1 } };
  if (this.loginAttempts+1 >= 5 && !this.isLocked) upd.$set = { lockUntil: new Date(Date.now()+30*60*1000) };
  return this.updateOne(upd);
};
schema.methods.toJSON = function(){ const o=this.toObject(); delete o.password; delete o.refreshToken; delete o.loginAttempts; delete o.lockUntil; delete o.__v; return o; };
schema.statics.findByEmail = function(email){ return this.findOne({ email:email.toLowerCase() }).select('+password +refreshToken'); };
schema.statics.ROLES = ROLES;
const User = mongoose.model('User', schema);
module.exports = User; module.exports.ROLES = ROLES;
