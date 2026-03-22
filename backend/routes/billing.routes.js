const r = require('express').Router();
const c = require('../controllers/billing.controller');
const { protect, staffAndAdmin } = require('../middleware/auth.middleware');
r.use(protect);
r.get('/', staffAndAdmin, c.getAll);
r.get('/:id', c.getById);
r.get('/:id/pdf', c.downloadPDF);
r.post('/generate', staffAndAdmin, c.generateBill);
module.exports = r;
