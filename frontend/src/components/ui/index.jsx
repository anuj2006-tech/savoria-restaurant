import React from 'react';
import { clsx } from 'clsx';

export const Input = React.forwardRef(({ label, error, icon, rightElement, className, id, ...props }, ref) => {
  const iid = id || label?.toLowerCase().replace(/\s/g, '-');
  return (
    <div className="w-full">
      {label && <label htmlFor={iid} className="block text-sm font-medium text-stone-700 mb-1.5">{label}</label>}
      <div className="relative">
        {icon && <div className="absolute left-3 top-1/2 -translate-y-1/2 text-stone-400 pointer-events-none">{icon}</div>}
        <input ref={ref} id={iid} className={clsx('input-field', icon && 'pl-10', rightElement && 'pr-12', error && 'error', className)} {...props} />
        {rightElement && <div className="absolute right-3 top-1/2 -translate-y-1/2">{rightElement}</div>}
      </div>
      {error && <p className="mt-1.5 text-xs text-red-500">{error}</p>}
    </div>
  );
});
Input.displayName = 'Input';

export const Button = ({ variant = 'primary', size = 'md', loading, fullWidth, children, className, disabled, ...props }) => (
  <button
    className={clsx(
      'inline-flex items-center justify-center gap-2 font-semibold rounded-xl transition-all focus:outline-none focus:ring-2 focus:ring-offset-2 disabled:opacity-50 disabled:cursor-not-allowed',
      {
        'bg-brand-600 hover:bg-brand-700 text-white focus:ring-brand-500': variant === 'primary',
        'bg-white hover:bg-stone-50 text-stone-700 border border-stone-200 focus:ring-stone-400': variant === 'secondary',
        'hover:bg-stone-100 text-stone-600': variant === 'ghost',
        'bg-red-500 hover:bg-red-600 text-white focus:ring-red-400': variant === 'danger',
        'px-3 py-1.5 text-xs': size === 'sm',
        'px-4 py-2.5 text-sm': size === 'md',
        'px-6 py-3 text-base': size === 'lg',
        'w-full': fullWidth,
      },
      className
    )}
    disabled={disabled || loading}
    {...props}
  >
    {loading && (
      <svg className="animate-spin h-4 w-4" fill="none" viewBox="0 0 24 24">
        <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
        <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
      </svg>
    )}
    {children}
  </button>
);

export const RoleBadge = ({ role }) => {
  const m = { admin: 'badge-admin', staff: 'badge-staff', customer: 'badge-customer' };
  return <span className={m[role]}>{role?.charAt(0).toUpperCase() + role?.slice(1)}</span>;
};

export const StatusBadge = ({ status }) => {
  const m = {
    Pending:   'status-pending',
    Preparing: 'status-preparing',
    Served:    'status-served',
    Completed: 'status-completed',
    Cancelled: 'status-cancelled',
    Available: 'bg-green-100 text-green-700 text-xs font-semibold px-2.5 py-1 rounded-full',
    Occupied:  'bg-red-100 text-red-700 text-xs font-semibold px-2.5 py-1 rounded-full',
    Reserved:  'bg-yellow-100 text-yellow-700 text-xs font-semibold px-2.5 py-1 rounded-full',
    Cleaning:  'bg-blue-100 text-blue-700 text-xs font-semibold px-2.5 py-1 rounded-full',
  };
  return <span className={m[status] || 'bg-stone-100 text-stone-600 text-xs font-semibold px-2.5 py-1 rounded-full'}>{status}</span>;
};

export const Alert = ({ type = 'error', message }) => {
  const s = {
    error:   'bg-red-50 text-red-700 border-red-200',
    success: 'bg-green-50 text-green-700 border-green-200',
    warning: 'bg-amber-50 text-amber-700 border-amber-200',
    info:    'bg-blue-50 text-blue-700 border-blue-200',
  };
  return <div className={clsx('border rounded-xl px-4 py-3 text-sm font-medium', s[type])}>{message}</div>;
};

/* Modal — header + scrollable body + sticky footer */
export const Modal = ({ open, onClose, title, children, footer }) => {
  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
      <div className="fixed inset-0 bg-black/40" onClick={onClose} />
      <div className="relative bg-white rounded-2xl shadow-2xl w-full max-w-lg z-10 flex flex-col" style={{ maxHeight: '90vh' }}>
        <div className="flex items-center justify-between px-6 pt-5 pb-4 border-b border-stone-100 flex-shrink-0">
          <h3 className="text-lg font-semibold text-stone-900">{title}</h3>
          <button onClick={onClose} className="text-stone-400 hover:text-stone-600 text-xl leading-none">✕</button>
        </div>
        <div className="overflow-y-auto flex-1 px-6 py-4">{children}</div>
        {footer && (
          <div className="px-6 py-4 border-t border-stone-100 flex-shrink-0 bg-white rounded-b-2xl">{footer}</div>
        )}
      </div>
    </div>
  );
};

export const StatCard = ({ label, value, sub, icon, color }) => (
  <div className="card p-5 flex items-start justify-between">
    <div>
      <p className="text-sm text-stone-500 font-medium">{label}</p>
      <p className="text-2xl font-bold text-stone-900 mt-1">{value}</p>
      {sub && <p className="text-xs text-stone-400 mt-0.5">{sub}</p>}
    </div>
    <div className={`w-10 h-10 rounded-xl flex items-center justify-center ${color}`}>{icon}</div>
  </div>
);
