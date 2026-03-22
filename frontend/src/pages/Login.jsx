import React, { useState } from 'react';
import { Link, useNavigate, useLocation } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { Mail, Lock, Eye, EyeOff, ChefHat } from 'lucide-react';
import toast from 'react-hot-toast';
import { useAuth } from '../context/AuthContext';
import { Input, Button, Alert } from '../components/ui';
import { getAxiosError } from '../utils/error';

export default function Login() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const from = location.state?.from?.pathname;
  const [showPw, setShowPw] = useState(false);
  const [apiErr, setApiErr] = useState('');
  const { register, handleSubmit, formState: { errors, isSubmitting } } = useForm();

  const onSubmit = async d => {
    setApiErr('');
    try {
      await login(d);
      toast.success('Welcome back!');
      navigate(from || '/', { replace: true });
    } catch (e) { setApiErr(getAxiosError(e)); }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-stone-100 via-orange-50 to-stone-100 flex">
      {/* Left branding panel */}
      <div className="hidden lg:flex lg:w-1/2 bg-brand-700 relative overflow-hidden flex-col justify-between p-12">
        <div className="absolute inset-0 opacity-10">
          {[...Array(6)].map((_, i) => (
            <div key={i} className="absolute rounded-full border border-white"
              style={{ width: `${(i+1)*120}px`, height: `${(i+1)*120}px`, top:'50%', left:'50%', transform:'translate(-50%,-50%)' }}/>
          ))}
        </div>
        <div className="relative z-10">
          <div className="flex items-center gap-3 mb-16">
            <div className="w-10 h-10 bg-white/20 rounded-xl flex items-center justify-center">
              <ChefHat className="w-6 h-6 text-white"/>
            </div>
            <span className="text-white font-display font-semibold text-xl">DineFlow</span>
          </div>
          <h1 className="text-white font-display text-5xl font-bold leading-tight mb-6">
            Manage your<br/>restaurant with<br/>confidence.
          </h1>
          <p className="text-orange-200 text-lg">Orders, billing, inventory and your team — all in one place.</p>
        </div>
        <div className="relative z-10 grid grid-cols-3 gap-4">
          {[{l:'Orders/day',v:'500+'},{l:'Tables',v:'50+'},{l:'Roles',v:'3'}].map(s=>(
            <div key={s.l} className="bg-white/10 rounded-2xl p-4">
              <p className="text-white font-display text-2xl font-bold">{s.v}</p>
              <p className="text-orange-200 text-sm mt-1">{s.l}</p>
            </div>
          ))}
        </div>
      </div>

      {/* Right form panel */}
      <div className="flex-1 flex items-center justify-center p-6 lg:p-12">
        <div className="w-full max-w-md animate-slide-up">
          {/* Mobile logo */}
          <div className="flex items-center gap-2 mb-8 lg:hidden">
            <div className="w-9 h-9 bg-brand-600 rounded-xl flex items-center justify-center">
              <ChefHat className="w-5 h-5 text-white"/>
            </div>
            <span className="font-display font-semibold text-lg">DineFlow</span>
          </div>

          <div className="mb-8">
            <h2 className="text-3xl font-display font-bold text-stone-900 mb-2">Welcome back</h2>
            <p className="text-stone-500">Sign in to continue</p>
          </div>

          <form onSubmit={handleSubmit(onSubmit)} className="space-y-4" noValidate>
            {apiErr && <Alert message={apiErr}/>}
            <Input label="Email" type="email" placeholder="you@example.com"
              icon={<Mail className="w-4 h-4"/>} error={errors.email?.message} autoComplete="email"
              {...register('email',{ required:'Required', pattern:{ value:/^\S+@\S+\.\S+$/, message:'Invalid email' } })}/>
            <Input label="Password" type={showPw?'text':'password'} placeholder="••••••••"
              icon={<Lock className="w-4 h-4"/>} error={errors.password?.message} autoComplete="current-password"
              rightElement={
                <button type="button" onClick={()=>setShowPw(!showPw)} className="text-stone-400 hover:text-stone-600">
                  {showPw ? <EyeOff className="w-4 h-4"/> : <Eye className="w-4 h-4"/>}
                </button>
              }
              {...register('password',{ required:'Required' })}/>
            <Button type="submit" fullWidth size="lg" loading={isSubmitting}>Sign in</Button>
          </form>

          <p className="mt-6 text-center text-stone-500 text-sm">
            No account?{' '}<Link to="/signup" className="text-brand-600 hover:text-brand-700 font-semibold">Create one</Link>
          </p>

          <div className="mt-6 p-4 bg-stone-100 rounded-2xl">
            <p className="text-xs font-semibold text-stone-500 uppercase tracking-wide mb-2">Demo credentials</p>
            <div className="space-y-1 text-xs text-stone-600 font-mono">
              <div>admin@dineflow.com &nbsp;/ Admin@1234</div>
              <div>staff@dineflow.com &nbsp;/ Staff@1234</div>
              <div>customer@dineflow.com / Customer@1234</div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
