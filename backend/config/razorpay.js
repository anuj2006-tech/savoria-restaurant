const Razorpay = require('razorpay');

let instance = null;

const getRazorpay = () => {
  if (!instance) {
    if (!process.env.RAZORPAY_KEY_ID || process.env.RAZORPAY_KEY_ID.includes('REPLACE')) {
      throw new Error('RAZORPAY_KEY_ID is not configured. Add it to your .env file.');
    }
    if (!process.env.RAZORPAY_SECRET || process.env.RAZORPAY_SECRET.includes('REPLACE')) {
      throw new Error('RAZORPAY_SECRET is not configured. Add it to your .env file.');
    }
    instance = new Razorpay({
      key_id:     process.env.RAZORPAY_KEY_ID,
      key_secret: process.env.RAZORPAY_SECRET,
    });
  }
  return instance;
};

module.exports = { getRazorpay };
