const { body, validationResult } = require('express-validator');
const handle = (req, res, next) => {
  const errs = validationResult(req);
  if (!errs.isEmpty()) return res.status(422).json({ success:false, message:'Validation failed', errors: errs.array().map(e=>({field:e.path,message:e.msg})) });
  next();
};
module.exports = {
  validateSignup: [
    body('name').trim().notEmpty().isLength({min:2,max:50}),
    body('email').trim().isEmail().normalizeEmail(),
    body('password').notEmpty().isLength({min:8}).matches(/[A-Z]/).matches(/[a-z]/).matches(/[0-9]/).matches(/[!@#$%^&*]/),
    body('confirmPassword').custom((v,{req})=>{ if(v!==req.body.password) throw new Error('Passwords do not match'); return true; }),
    handle,
  ],
  validateLogin: [ body('email').trim().isEmail().normalizeEmail(), body('password').notEmpty(), handle ],
  validateRefreshToken: [ body('refreshToken').notEmpty(), handle ],
};
