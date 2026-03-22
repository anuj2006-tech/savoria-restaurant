const mongoose = require('mongoose');
const schema = new mongoose.Schema({
  tableNumber: { type:Number, required:true, unique:true },
  capacity:    { type:Number, required:true, default:4 },
  status:      { type:String, enum:['Available','Occupied','Reserved','Cleaning'], default:'Available' },
  currentOrder:{ type:mongoose.Schema.Types.ObjectId, ref:'Order' },
  location:    { type:String, enum:['Indoor','Outdoor','Terrace','Private'], default:'Indoor' },
  qrCode:      { type:String },
}, { timestamps:true });
module.exports = mongoose.model('Table', schema);
