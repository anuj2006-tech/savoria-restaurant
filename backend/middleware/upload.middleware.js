const multer = require('multer');
const path = require('path');
const storage = multer.diskStorage({
  destination: (_, __, cb) => cb(null, 'uploads/menu/'),
  filename: (_, file, cb) => cb(null, `${Date.now()}-${Math.round(Math.random()*1e9)}${path.extname(file.originalname)}`),
});
const fileFilter = (_, file, cb) => {
  if (/image\/(jpeg|jpg|png|webp)/.test(file.mimetype)) cb(null, true);
  else cb(new Error('Only jpeg/png/webp images allowed'), false);
};
module.exports = multer({ storage, fileFilter, limits: { fileSize: 5*1024*1024 } });
