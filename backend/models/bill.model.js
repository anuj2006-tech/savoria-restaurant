const mongoose = require('mongoose');
const schema = new mongoose.Schema({
  billNumber:   { type:String, unique:true },
  order:        { type:mongoose.Schema.Types.ObjectId, ref:'Order', required:true },
  customer:     { type:mongoose.Schema.Types.ObjectId, ref:'User' },
  items:        [{ name:String, quantity:Number, price:Number, subtotal:Number }],
  subtotal:     { type:Number, required:true },
  gstRate:      { type:Number, default:0.18 },
  gstAmount:    { type:Number, required:true },
  discount:     { type:Number, default:0 },
  total:        { type:Number, required:true },
  paymentMethod:{ type:String, enum:['Cash','UPI','Card','Online'], required:true },
  isPaid:       { type:Boolean, default:false },
  paidAt:       { type:Date },
}, { timestamps:true });
schema.pre('save', function(next){
  if (!this.billNumber) this.billNumber = `BILL-${Date.now()}-${Math.floor(Math.random()*1000)}`;
  next();
});
module.exports = mongoose.model('Bill', schema);
