const r = require('express').Router();
const c = require('../controllers/table.controller');
const { protect, adminOnly, staffAndAdmin } = require('../middleware/auth.middleware');
r.get('/', protect, c.getAll);
r.post('/', protect, adminOnly, c.create);
r.put('/:id', protect, adminOnly, c.update);
r.delete('/:id', protect, adminOnly, c.delete);
r.patch('/:id/status', protect, staffAndAdmin, c.updateStatus);
module.exports = r;
