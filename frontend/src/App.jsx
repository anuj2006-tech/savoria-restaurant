import React, { lazy, Suspense } from 'react';
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { Toaster } from 'react-hot-toast';
import { AuthProvider, useAuth } from './context/AuthContext';
import { ProtectedRoute, PublicOnlyRoute } from './components/auth/ProtectedRoute';
import AppLayout from './components/layout/AppLayout';
import Login from './pages/Login';
import Signup from './pages/Signup';

// Lazy load pages
const AdminDashboard    = lazy(() => import('./pages/admin/AdminDashboard'));
const StaffDashboard    = lazy(() => import('./pages/staff/StaffDashboard'));
const CustomerDashboard = lazy(() => import('./pages/customer/CustomerDashboard'));
const MenuPage          = lazy(() => import('./pages/Menu'));
const OrdersPage        = lazy(() => import('./pages/Orders'));
const MyOrdersPage      = lazy(() => import('./pages/customer/MyOrders'));
const CheckoutPage      = lazy(() => import('./pages/customer/Checkout'));
const PaymentsPage      = lazy(() => import('./pages/admin/Payments'));
const BillingPage       = lazy(() => import('./pages/Billing'));
const TablesPage        = lazy(() => import('./pages/Tables'));
const InventoryPage     = lazy(() => import('./pages/Inventory'));
const AnalyticsPage     = lazy(() => import('./pages/Analytics'));
const CustomersPage     = lazy(() => import('./pages/Customers'));
const UsersPage         = lazy(() => import('./pages/admin/Users'));

// Loader
const Spinner = () => (
  <div className="min-h-screen flex items-center justify-center bg-stone-50">
    <div className="w-10 h-10 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin" />
  </div>
);

// Role redirect
const ROLE_HOME = {
  admin: '/admin',
  staff: '/staff',
  customer: '/customer',
};

// Root redirect
const RootRedirect = () => {
  const { isAuthenticated, isLoading, user } = useAuth();

  if (isLoading) return <Spinner />;
  if (!isAuthenticated) return <Navigate to="/login" replace />;

  return <Navigate to={ROLE_HOME[user?.role] || '/login'} replace />;
};

// Wrapper for protected pages
const Page = (Component, roles) => (
  <ProtectedRoute allowedRoles={roles}>
    <AppLayout>
      <Component />
    </AppLayout>
  </ProtectedRoute>
);

export default function App() {
  return (
    <BrowserRouter>
      <AuthProvider>
        <Toaster
          position="top-right"
          toastOptions={{
            style: {
              borderRadius: '12px',
              fontFamily: 'Plus Jakarta Sans, sans-serif',
              fontSize: '14px',
            },
            success: {
              iconTheme: { primary: '#16a34a', secondary: '#fff' },
            },
            error: {
              iconTheme: { primary: '#dc2626', secondary: '#fff' },
            },
          }}
        />

        <Suspense fallback={<Spinner />}>
          <Routes>

            {/* Public */}
            <Route path="/login" element={<PublicOnlyRoute><Login /></PublicOnlyRoute>} />
            <Route path="/signup" element={<PublicOnlyRoute><Signup /></PublicOnlyRoute>} />
            <Route path="/" element={<RootRedirect />} />

            {/* Admin */}
            <Route path="/admin" element={Page(AdminDashboard, ['admin'])} />
            <Route path="/inventory" element={Page(InventoryPage, ['admin'])} />
            <Route path="/analytics" element={Page(AnalyticsPage, ['admin'])} />
            <Route path="/customers" element={Page(CustomersPage, ['admin'])} />
            <Route path="/users" element={Page(UsersPage, ['admin'])} />

            {/* Staff */}
            <Route path="/staff" element={Page(StaffDashboard, ['staff'])} />

            {/* Shared */}
            <Route path="/orders" element={Page(OrdersPage, ['admin', 'staff'])} />
            <Route path="/billing" element={Page(BillingPage, ['admin', 'staff'])} />
            <Route path="/tables" element={Page(TablesPage, ['admin', 'staff'])} />

            {/* All users */}
            <Route path="/menu" element={Page(MenuPage, ['admin', 'staff', 'customer'])} />

            {/* Customer */}
            <Route path="/customer" element={Page(CustomerDashboard, ['customer'])} />
            <Route path="/my-orders" element={Page(MyOrdersPage, ['customer'])} />

            {/* ✅ PAYMENT FIXED */}
            <Route
              path="/checkout/:orderId"
              element={Page(CheckoutPage, ['customer', 'staff', 'admin'])}
            />
            <Route
              path="/payments"
              element={Page(PaymentsPage, ['admin'])}
            />

            {/* 404 */}
            <Route
              path="*"
              element={
                <div className="min-h-screen flex flex-col items-center justify-center bg-stone-50 text-center">
                  <p className="text-8xl font-display font-bold text-stone-200">404</p>
                  <p className="text-stone-500 mt-2 mb-6">Page not found</p>
                  <a href="/" className="btn-primary">Go home</a>
                </div>
              }
            />

          </Routes>
        </Suspense>
      </AuthProvider>
    </BrowserRouter>
  );
}