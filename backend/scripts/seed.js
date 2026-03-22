require('dotenv').config({ path: require('path').join(__dirname,'../.env') });
const mongoose = require('mongoose');
const User = require('../models/user.model');
const MenuItem = require('../models/menuItem.model');
const Table = require('../models/table.model');
const Inventory = require('../models/inventory.model');

const USERS = [
  { name:'Admin User',    email:'admin@savoria.com',    password:'Admin@1234',    role:'admin' },
  { name:'Chef Rajan',    email:'staff@savoria.com',    password:'Staff@1234',    role:'staff' },
  { name:'Priya Sharma',  email:'customer@savoria.com', password:'Customer@1234', role:'customer' },
];
const MENU = [
  { name:'Paneer Tikka',       category:'Starters',     price:320, description:'Marinated cottage cheese grilled to perfection', isVeg:true,  isAvailable:true },
  { name:'Chicken Wings',      category:'Starters',     price:380, description:'Crispy wings with tangy dip',                   isVeg:false, isAvailable:true },
  { name:'Veg Spring Rolls',   category:'Starters',     price:220, description:'Crispy rolls stuffed with fresh veggies',       isVeg:true,  isAvailable:true },
  { name:'Butter Chicken',     category:'Main Course',  price:480, description:'Classic creamy tomato-based curry',             isVeg:false, isAvailable:true },
  { name:'Dal Makhani',        category:'Main Course',  price:320, description:'Slow-cooked black lentils with butter',         isVeg:true,  isAvailable:true },
  { name:'Grilled Fish',       category:'Main Course',  price:560, description:'Fresh fish fillet with herb sauce',             isVeg:false, isAvailable:true },
  { name:'Veg Biryani',        category:'Main Course',  price:350, description:'Fragrant basmati rice with seasonal vegetables', isVeg:true, isAvailable:true },
  { name:'Mango Lassi',        category:'Drinks',       price:120, description:'Refreshing yogurt drink with mango pulp',       isVeg:true,  isAvailable:true },
  { name:'Fresh Lime Soda',    category:'Drinks',       price:80,  description:'Tangy lime with sparkling water',               isVeg:true,  isAvailable:true },
  { name:'Cold Coffee',        category:'Drinks',       price:150, description:'Chilled coffee blended with ice cream',         isVeg:true,  isAvailable:true },
  { name:'Masala Chai',        category:'Drinks',       price:60,  description:'Spiced Indian tea',                             isVeg:true,  isAvailable:true },
  { name:'Gulab Jamun',        category:'Desserts',     price:150, description:'Soft milk solids dumplings in sugar syrup',     isVeg:true,  isAvailable:true },
  { name:'Mango Cheesecake',   category:'Desserts',     price:250, description:'Creamy cheesecake with fresh mango topping',    isVeg:true,  isAvailable:true },
  { name:'Chocolate Brownie',  category:'Desserts',     price:200, description:'Warm fudgy brownie with vanilla ice cream',     isVeg:true,  isAvailable:true },
];
const TABLES = [
  { tableNumber:1, capacity:2, location:'Indoor' }, { tableNumber:2, capacity:4, location:'Indoor' },
  { tableNumber:3, capacity:4, location:'Indoor' }, { tableNumber:4, capacity:6, location:'Indoor' },
  { tableNumber:5, capacity:2, location:'Outdoor'}, { tableNumber:6, capacity:4, location:'Outdoor'},
  { tableNumber:7, capacity:8, location:'Private'}, { tableNumber:8, capacity:4, location:'Terrace'},
];
const INVENTORY = [
  { name:'Chicken',      category:'Meat',       quantity:10,  unit:'kg', minStock:3,  costPerUnit:220 },
  { name:'Paneer',       category:'Dairy',      quantity:5,   unit:'kg', minStock:2,  costPerUnit:280 },
  { name:'Onions',       category:'Vegetables', quantity:15,  unit:'kg', minStock:5,  costPerUnit:30  },
  { name:'Tomatoes',     category:'Vegetables', quantity:8,   unit:'kg', minStock:3,  costPerUnit:40  },
  { name:'Basmati Rice', category:'Grains',     quantity:25,  unit:'kg', minStock:5,  costPerUnit:90  },
  { name:'Milk',         category:'Dairy',      quantity:10,  unit:'L',  minStock:3,  costPerUnit:60  },
  { name:'Mango Pulp',   category:'Beverages',  quantity:6,   unit:'L',  minStock:2,  costPerUnit:120 },
  { name:'Garam Masala', category:'Spices',     quantity:1.5, unit:'kg', minStock:0.5,costPerUnit:350 },
];

(async () => {
  await mongoose.connect(process.env.MONGO_URI);
  console.log('✅ Connected');

  for (const u of USERS) {
    if (await User.findOne({ email:u.email })) { console.log(`⏭ Skip user: ${u.email}`); continue; }
    await User.create(u); console.log(`✅ User: ${u.role} — ${u.email} / ${u.password}`);
  }
  if (await MenuItem.countDocuments()===0) {
    await MenuItem.insertMany(MENU); console.log(`✅ Menu: ${MENU.length} items`);
  } else { console.log('⏭ Menu already seeded'); }
  if (await Table.countDocuments()===0) {
    await Table.insertMany(TABLES); console.log(`✅ Tables: ${TABLES.length} tables`);
  } else { console.log('⏭ Tables already seeded'); }
  if (await Inventory.countDocuments()===0) {
    await Inventory.insertMany(INVENTORY); console.log(`✅ Inventory: ${INVENTORY.length} items`);
  } else { console.log('⏭ Inventory already seeded'); }

  await mongoose.disconnect(); console.log('\n🎉 Seed complete!'); process.exit(0);
})();
