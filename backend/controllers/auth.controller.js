const User = require('../models/user.model');
const { generateAccessToken, generateRefreshToken, verifyRefreshToken, buildPayload } = require('../config/jwt');

const sendTokens = async (user, code, res) => {
  const payload = buildPayload(user);
  const accessToken  = generateAccessToken(payload);
  const refreshToken = generateRefreshToken(payload);
  user.refreshToken = refreshToken; user.lastLogin = new Date();
  await user.save({ validateBeforeSave:false });
  res.status(code).json({ success:true, data:{ user:user.toJSON(), accessToken, refreshToken } });
};

module.exports = {
  signup: async (req, res, next) => {
    try {
      const { name, email, password, phone, role } = req.body;
      if (await User.findOne({ email:email.toLowerCase() })) return res.status(409).json({ success:false, message:'Email already registered.' });
      const user = await User.create({ name, email, password, phone, role: role==='staff'?'staff':'customer' });
      await sendTokens(user, 201, res);
    } catch(e) { next(e); }
  },
  login: async (req, res, next) => {
    try {
      const { email, password } = req.body;
      const user = await User.findByEmail(email);
      if (!user) return res.status(401).json({ success:false, message:'Invalid email or password.' });
      if (user.isLocked) return res.status(423).json({ success:false, message:`Account locked. Try again in ${Math.ceil((user.lockUntil-Date.now())/60000)} min.` });
      if (!user.isActive) return res.status(403).json({ success:false, message:'Account deactivated.' });
      if (!await user.comparePassword(password)) { await user.incrementLoginAttempts(); return res.status(401).json({ success:false, message:'Invalid email or password.' }); }
      await user.resetLoginAttempts();
      await sendTokens(user, 200, res);
    } catch(e) { next(e); }
  },
  refreshToken: async (req, res, next) => {
    try {
      let decoded; try { decoded = verifyRefreshToken(req.body.refreshToken); } catch { return res.status(401).json({ success:false, message:'Invalid refresh token.' }); }
      const user = await User.findById(decoded.id).select('+refreshToken');
      if (!user||user.refreshToken!==req.body.refreshToken) return res.status(401).json({ success:false, message:'Token revoked.' });
      await sendTokens(user, 200, res);
    } catch(e) { next(e); }
  },
  logout: async (req, res, next) => {
    try { await User.findByIdAndUpdate(req.user._id, { $unset:{refreshToken:1} }); res.json({ success:true, message:'Logged out.' }); }
    catch(e) { next(e); }
  },
  getMe: (req, res) => res.json({ success:true, data:{ user:req.user } }),
  changePassword: async (req, res, next) => {
    try {
      const user = await User.findById(req.user._id).select('+password');
      if (!await user.comparePassword(req.body.currentPassword)) return res.status(400).json({ success:false, message:'Current password incorrect.' });
      user.password = req.body.newPassword; await user.save();
      res.json({ success:true, message:'Password changed.' });
    } catch(e) { next(e); }
  },
  createStaff: async (req, res, next) => {
    try {
      const { name, email, password, phone, role } = req.body;
      if (await User.findOne({ email:email.toLowerCase() })) return res.status(409).json({ success:false, message:'Email already registered.' });
      const user = await User.create({ name, email, password, phone, role:['staff','admin'].includes(role)?role:'staff' });
      res.status(201).json({ success:true, data:{ user:user.toJSON() } });
    } catch(e) { next(e); }
  },
};
