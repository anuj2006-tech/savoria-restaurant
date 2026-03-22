import api from './client';
export const authApi = {
  signup:         d  => api.post('/auth/signup', d),
  login:          d  => api.post('/auth/login', d),
  logout:         () => api.post('/auth/logout'),
  getMe:          () => api.get('/auth/me'),
  changePassword: d  => api.patch('/auth/change-password', d),
};
export const userApi = {
  getAll:    p  => api.get('/users', { params: p }),
  getById:   id => api.get(`/users/${id}`),
  update:    (id,d) => api.patch(`/users/${id}`, d),
  deactivate:id => api.delete(`/users/${id}`),
  getStats:  () => api.get('/users/stats'),
};
