const r = require('express').Router();
const c = require('../controllers/customer.controller');
const { protect, adminOnly } = require('../middleware/auth.middleware');
r.use(protect, adminOnly);
r.get('/', c.getAll);
r.get('/:id', c.getById);
r.patch('/:id/loyalty', c.updateLoyalty);
r.patch('/:id/discount', c.applyDiscount);
module.exports = r;
