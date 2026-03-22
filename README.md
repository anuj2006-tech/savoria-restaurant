# 🍽 Savoria — Full Restaurant Management System (12 Modules)

## Quick Start

```bash
# Terminal 1 — Backend
cd backend && npm install && node scripts/seed.js && npm run dev

# Terminal 2 — Frontend
cd frontend && npm install && npm run dev
```

Open: http://localhost:5173

## Demo Accounts
| Role     | Email                  | Password       |
|----------|------------------------|----------------|
| Admin    | admin@savoria.com      | Admin@1234     |
| Staff    | staff@savoria.com      | Staff@1234     |
| Customer | customer@savoria.com   | Customer@1234  |

## Modules Included
1. Auth — JWT, RBAC, bcrypt, account locking
2. Menu — CRUD, image upload, categories, availability toggle
3. Orders — Create, status tracking, table assignment, cancel
4. Billing — Auto bill, GST 18%, PDF invoice, payment methods
5. Tables — Add/edit, status dashboard, QR codes
6. Inventory — Stock tracking, low-stock alerts, restock
7. Analytics — Revenue charts, top items, category breakdown
8. Customers — Order history, loyalty points, discounts
9. Security — Rate limiting, JWT refresh, input validation
10. UI — Responsive sidebar, notifications, role-based nav
11. Online Ordering — Customer cart, place/cancel orders
12. Advanced — QR menu integration in table creation

## API Endpoints
- POST /api/auth/signup|login|logout|refresh
- GET  /api/auth/me
- GET|POST|PUT|DELETE /api/menu
- GET|POST|PATCH /api/orders
- GET|POST /api/billing + GET /api/billing/:id/pdf
- GET|POST|PUT|DELETE /api/tables
- GET|POST|PUT|DELETE /api/inventory
- GET /api/analytics/summary|daily-revenue|top-items|...
- GET|PATCH /api/customers
