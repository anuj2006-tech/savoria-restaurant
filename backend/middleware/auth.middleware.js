const { verifyAccessToken } = require('../config/jwt');
const User = require('../models/user.model');

const protect = async (req, res, next) => {
  try {
    const auth = req.headers.authorization;
    if (!auth?.startsWith('Bearer ')) return res.status(401).json({ success:false, message:'No token.' });
    let decoded;
    try { decoded = verifyAccessToken(auth.split(' ')[1]); }
    catch(e) { return res.status(401).json({ success:false, message: e.name==='TokenExpiredError'?'Token expired.':'Invalid token.', code: e.name==='TokenExpiredError'?'TOKEN_EXPIRED':'TOKEN_INVALID' }); }
    const user = await User.findById(decoded.id);
    if (!user||!user.isActive) return res.status(401).json({ success:false, message:'Unauthorized.' });
    req.user = user; next();
  } catch(e) { next(e); }
};

const authorize = (...roles) => (req, res, next) => {
  if (!roles.includes(req.user?.role)) return res.status(403).json({ success:false, message:`Access denied.`, code:'FORBIDDEN' });
  next();
};

module.exports = { protect, authorize, adminOnly: authorize('admin'), staffAndAdmin: authorize('admin','staff') };
