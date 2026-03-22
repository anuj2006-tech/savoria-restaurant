import axios from 'axios';
const api = axios.create({ baseURL:'/api', timeout:15000 });
api.interceptors.request.use(cfg=>{ const t=localStorage.getItem('accessToken'); if(t) cfg.headers.Authorization=`Bearer ${t}`; return cfg; });
api.interceptors.response.use(r=>r, async err=>{
  const orig=err.config;
  if (err.response?.status===401&&err.response?.data?.code==='TOKEN_EXPIRED'&&!orig._retry) {
    orig._retry=true;
    const rt=localStorage.getItem('refreshToken');
    if (!rt) { window.dispatchEvent(new Event('auth:logout')); return Promise.reject(err); }
    try {
      const { data }=await axios.post('/api/auth/refresh',{refreshToken:rt});
      localStorage.setItem('accessToken',data.data.accessToken);
      localStorage.setItem('refreshToken',data.data.refreshToken);
      orig.headers.Authorization=`Bearer ${data.data.accessToken}`;
      return api(orig);
    } catch { window.dispatchEvent(new Event('auth:logout')); }
  }
  return Promise.reject(err);
});
export default api;
