import api from './client';

// ── Auth API ───────────────────────────────────────────────
export const authApi = {
  signup: d => api.post('/auth/signup', d),
  login: d => api.post('/auth/login', d),
  logout: () => api.post('/auth/logout'),
  getMe: () => api.get('/auth/me'),
  changePassword: d => api.patch('/auth/change-password', d),
  createStaff: d => api.post('/auth/admin/create-staff', d),
};

// ── User API ───────────────────────────────────────────────
export const userApi = {
  getAll: p => api.get('/users', { params: p }),
  getById: id => api.get(`/users/${id}`),
  update: (id, d) => api.patch(`/users/${id}`, d),
  deactivate: id => api.delete(`/users/${id}`),
  getStats: () => api.get('/users/stats'),
};

// ── Menu API ───────────────────────────────────────────────
export const menuApi = {
  getAll: p => api.get('/menu', { params: p }),
  getById: id => api.get(`/menu/${id}`),
  create: d => api.post('/menu', d, {
    headers: { 'Content-Type': 'multipart/form-data' }
  }),
  update: (id, d) => api.put(`/menu/${id}`, d, {
    headers: { 'Content-Type': 'multipart/form-data' }
  }),
  delete: id => api.delete(`/menu/${id}`),
  toggle: id => api.patch(`/menu/${id}/toggle`),
};

// ── Table API ───────────────────────────────────────────────
export const tableApi = {
  getAll: p => api.get('/tables', { params: p }),
  create: d => api.post('/tables', d),
  update: (id, d) => api.put(`/tables/${id}`, d),
  delete: id => api.delete(`/tables/${id}`),
  updateStatus: (id, s) => api.patch(`/tables/${id}/status`, { status: s }),
};

// ── Order API ───────────────────────────────────────────────
export const orderApi = {
  getAll: p => api.get('/orders', { params: p }),
  getById: id => api.get(`/orders/${id}`),
  create: d => api.post('/orders', d),
  updateStatus: (id, s) => api.patch(`/orders/${id}/status`, { status: s }),
  addItems: (id, d) => api.post(`/orders/${id}/items`, d),
  cancel: id => api.patch(`/orders/${id}/cancel`),
  getMyOrders: () => api.get('/orders/my'),
};

// ── Billing API ─────────────────────────────────────────────
export const billingApi = {
  getAll: p => api.get('/billing', { params: p }),
  getById: id => api.get(`/billing/${id}`),
  generate: d => api.post('/billing/generate', d),
  downloadPDF: id => api.get(`/billing/${id}/pdf`, {
    responseType: 'blob'
  }),
};

// ── Inventory API ───────────────────────────────────────────
export const inventoryApi = {
  getAll: p => api.get('/inventory', { params: p }),
  getLowStock: () => api.get('/inventory/low-stock'),
  create: d => api.post('/inventory', d),
  update: (id, d) => api.put(`/inventory/${id}`, d),
  delete: id => api.delete(`/inventory/${id}`),
  restock: (id, q) => api.patch(`/inventory/${id}/restock`, {
    quantity: q
  }),
};

// ── Analytics API ───────────────────────────────────────────
export const analyticsApi = {
  getSummary: () => api.get('/analytics/summary'),
  getDailyRevenue: p => api.get('/analytics/daily-revenue', { params: p }),
  getTopItems: () => api.get('/analytics/top-items'),
  getOrdersByStatus: () => api.get('/analytics/orders-by-status'),
  getRevenueByCategory: () => api.get('/analytics/revenue-by-category'),
};

// ── Customer API ────────────────────────────────────────────
export const customerApi = {
  getAll: p => api.get('/customers', { params: p }),
  getById: id => api.get(`/customers/${id}`),
  updateLoyalty: (id, d) => api.patch(`/customers/${id}/loyalty`, d),
  applyDiscount: (id, d) => api.patch(`/customers/${id}/discount`, d),
};

// ── Payment API (FINAL CLEAN) ───────────────────────────────
export const paymentApi = {
  createOrder: (orderId) =>
    api.post('/payment/create-order', { orderId }),

  verify: (data) =>
    api.post('/payment/verify', data),

  getByOrder: (orderId) =>
    api.get(`/payment/${orderId}`),

  downloadInvoice: (orderId) =>
    api.get(`/payment/invoice/${orderId}`, {
      responseType: 'blob'
    }),

  getAll: (params) =>
    api.get('/payment/all', { params }),
};