const mongoose = require('mongoose');
const orderItemSchema = new mongoose.Schema({
  menuItem:  { type:mongoose.Schema.Types.ObjectId, ref:'MenuItem', required:true },
  name:      { type:String, required:true },
  quantity:  { type:Number, required:true, min:1 },
  price:     { type:Number, required:true },
  subtotal:  { type:Number, required:true },
  notes:     { type:String },
});
const schema = new mongoose.Schema({
  orderNumber:  { type:String, unique:true },
  table:        { type:mongoose.Schema.Types.ObjectId, ref:'Table' },
  customer:     { type:mongoose.Schema.Types.ObjectId, ref:'User' },
  staff:        { type:mongoose.Schema.Types.ObjectId, ref:'User' },
  items:        [orderItemSchema],
  status:       { type:String, enum:['Pending','Preparing','Served','Completed','Cancelled'], default:'Pending' },
  orderType:    { type:String, enum:['Dine-in','Takeaway','Delivery'], default:'Dine-in' },
  subtotal:     { type:Number, default:0 },
  gst:          { type:Number, default:0 },
  discount:     { type:Number, default:0 },
  total:        { type:Number, default:0 },
  notes:        { type:String },
  isPaid:       { type:Boolean, default:false },
  paymentMethod:{ type:String, enum:['Cash','UPI','Card','Online'] },
  statusHistory:[{ status:String, timestamp:{ type:Date, default:Date.now }, updatedBy:{ type:mongoose.Schema.Types.ObjectId, ref:'User' } }],
  estimatedTime:{ type:Number, default:30 },
  deliveryAddress: { street:String, city:String, pincode:String },
}, { timestamps:true });
schema.pre('save', function(next){
  if (!this.orderNumber) this.orderNumber = `ORD-${Date.now()}-${Math.floor(Math.random()*1000)}`;
  this.subtotal = this.items.reduce((s,i)=>s+i.subtotal,0);
  this.gst = parseFloat((this.subtotal * (parseFloat(process.env.GST_RATE)||0.18)).toFixed(2));
  this.total = parseFloat((this.subtotal + this.gst - this.discount).toFixed(2));
  next();
});
schema.index({ status:1, createdAt:-1 });
module.exports = mongoose.model('Order', schema);
