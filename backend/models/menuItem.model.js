const mongoose = require('mongoose');
const schema = new mongoose.Schema({
  name:         { type:String, required:true, trim:true },
  category:     { type:String, enum:['Starters','Main Course','Drinks','Desserts'], required:true },
  price:        { type:Number, required:true, min:0 },
  description:  { type:String, trim:true },
  image:        { type:String },
  isAvailable:  { type:Boolean, default:true },
  ingredients:  [{ type:String }],
  preparationTime: { type:Number, default:15 },
  isVeg:        { type:Boolean, default:true },
  ratings:      { avg:{ type:Number, default:0 }, count:{ type:Number, default:0 } },
}, { timestamps:true });
schema.index({ category:1, isAvailable:1 });
module.exports = mongoose.model('MenuItem', schema);
