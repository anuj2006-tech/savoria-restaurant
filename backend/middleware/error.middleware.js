module.exports = {
  notFound: (req, res, next) => { const e = new Error(`Not found: ${req.method} ${req.originalUrl}`); e.statusCode=404; next(e); },
  errorHandler: (err, req, res, _next) => {
    let code = err.statusCode||500, msg = err.message||'Server error';
    if (err.code===11000)              { code=409; msg=`${Object.keys(err.keyValue)[0]} already exists.`; }
    if (err.name==='ValidationError') { code=422; msg=Object.values(err.errors).map(e=>e.message).join(', '); }
    if (err.name==='CastError')       { code=400; msg=`Invalid ${err.path}`; }
    res.status(code).json({ success:false, message:msg });
  },
};
