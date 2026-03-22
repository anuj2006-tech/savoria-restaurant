const jwt = require('jsonwebtoken');
const OPT = { issuer: 'savoria', audience: 'savoria-client' };
module.exports = {
  generateAccessToken:  p => jwt.sign(p, process.env.JWT_SECRET,        { ...OPT, expiresIn: process.env.JWT_EXPIRES_IN||'7d' }),
  generateRefreshToken: p => jwt.sign(p, process.env.JWT_REFRESH_SECRET, { ...OPT, expiresIn: process.env.JWT_REFRESH_EXPIRES_IN||'30d' }),
  verifyAccessToken:    t => jwt.verify(t, process.env.JWT_SECRET, OPT),
  verifyRefreshToken:   t => jwt.verify(t, process.env.JWT_REFRESH_SECRET, OPT),
  buildPayload: u => ({ id: u._id.toString(), email: u.email, role: u.role, name: u.name }),
};
