const mongoose = require('mongoose');
const schema = new mongoose.Schema({
  name:       { type:String, required:true, trim:true },
  category:   { type:String, enum:['Vegetables','Dairy','Meat','Beverages','Spices','Grains','Other'], default:'Other' },
  quantity:   { type:Number, required:true, min:0 },
  unit:       { type:String, enum:['kg','g','L','ml','pcs','dozen'], default:'kg' },
  minStock:   { type:Number, required:true, default:5 },
  costPerUnit:{ type:Number, default:0 },
  supplier:   { type:String },
  expiryDate: { type:Date },
  lastRestocked:{ type:Date },
}, { timestamps:true });
schema.virtual('isLowStock').get(function(){ return this.quantity <= this.minStock; });
schema.index({ category:1 });
module.exports = mongoose.model('Inventory', schema);
