# Add these imports and routes to your App.jsx

## 1. Add imports (top of App.jsx):
```js
const CheckoutPage  = lazy(() => import('./pages/customer/Checkout'));
const PaymentsPage  = lazy(() => import('./pages/admin/Payments'));
```

## 2. Add routes inside <Routes>:
```jsx
{/* Customer checkout */}
<Route path="/checkout/:orderId" element={P(CheckoutPage, ['customer', 'staff', 'admin'])} />

{/* Admin payments */}
<Route path="/payments" element={P(PaymentsPage, ['admin'])} />
```

## 3. Add "Payments" to AppLayout.jsx NAV array:
```js
{ label:'Payments', icon:<CreditCard className="w-4 h-4"/>, to:'/payments', roles:['admin'] },
```
Import CreditCard from lucide-react in AppLayout.jsx.

## 4. Add "Pay Now" button to MyOrders.jsx:
In the order card, add:
```jsx
import { useNavigate } from 'react-router-dom';
// inside the order map:
{!o.isPaid && o.status !== 'Cancelled' && (
  <button onClick={() => navigate(`/checkout/${o._id}`)}
    className="flex items-center gap-1.5 px-3 py-1.5 bg-brand-600 text-white rounded-lg text-xs font-semibold hover:bg-brand-700 transition-colors">
    <CreditCard className="w-3.5 h-3.5"/>Pay Now
  </button>
)}
```

## 5. Add VITE_RAZORPAY_KEY_ID to frontend/.env:
```
VITE_RAZORPAY_KEY_ID=rzp_test_REPLACE_WITH_YOUR_KEY_ID
```
