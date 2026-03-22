import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { Mail, Lock, Eye, EyeOff, User, ChefHat } from 'lucide-react';
import toast from 'react-hot-toast';
import { useAuth } from '../context/AuthContext';
import { Input, Button, Alert } from '../components/ui';
import { getAxiosError } from '../utils/error';

export default function Signup() {
  const { signup } = useAuth();
  const navigate = useNavigate();
  const [showPw, setShowPw] = useState(false);
  const [apiErr, setApiErr] = useState('');
  const { register, handleSubmit, watch, formState: { errors, isSubmitting } } = useForm({ defaultValues: { role: 'customer' } });
  const pw = watch('password', '');

  const onSubmit = async d => {
    setApiErr('');
    try { await signup(d); toast.success('Account created! Welcome to DineFlow.'); navigate('/', { replace: true }); }
    catch (e) { setApiErr(getAxiosError(e)); }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-stone-100 via-orange-50 to-stone-100 flex items-center justify-center p-6">
      <div className="w-full max-w-lg animate-slide-up">
        <div className="text-center mb-8">
          <div className="inline-flex items-center justify-center w-14 h-14 bg-brand-600 rounded-2xl mb-4 shadow-lg shadow-brand-200">
            <ChefHat className="w-8 h-8 text-white"/>
          </div>
          <h1 className="text-3xl font-display font-bold text-stone-900 mb-1">Create account</h1>
          <p className="text-stone-500">Join DineFlow Restaurant Management</p>
        </div>

        <div className="card p-8 shadow-xl shadow-stone-100">
          <form onSubmit={handleSubmit(onSubmit)} className="space-y-4" noValidate>
            {apiErr && <Alert message={apiErr}/>}
            <div>
              <label className="block text-sm font-medium text-stone-700 mb-2">Account type</label>
              <div className="grid grid-cols-2 gap-3">
                {['customer','staff'].map(role=>(
                  <label key={role} className="flex items-center gap-3 p-3.5 border rounded-xl cursor-pointer transition-all has-[:checked]:border-brand-500 has-[:checked]:bg-brand-50 border-stone-200 hover:border-stone-300">
                    <input type="radio" value={role} className="sr-only" {...register('role')}/>
                    <div className="w-8 h-8 rounded-lg bg-stone-100 flex items-center justify-center">
                      {role==='customer'?<User className="w-4 h-4 text-stone-600"/>:<ChefHat className="w-4 h-4 text-stone-600"/>}
                    </div>
                    <div>
                      <p className="text-sm font-semibold capitalize">{role}</p>
                      <p className="text-xs text-stone-400">{role==='customer'?'Order food':'Manage orders'}</p>
                    </div>
                  </label>
                ))}
              </div>
            </div>
            <Input label="Full name" placeholder="John Doe" icon={<User className="w-4 h-4"/>} error={errors.name?.message}
              {...register('name',{ required:'Required', minLength:{ value:2, message:'Min 2 chars' } })}/>
            <Input label="Email" type="email" placeholder="you@example.com" icon={<Mail className="w-4 h-4"/>} error={errors.email?.message}
              {...register('email',{ required:'Required', pattern:{ value:/^\S+@\S+\.\S+$/, message:'Invalid email' } })}/>
            <Input label="Password" type={showPw?'text':'password'} placeholder="Min 8 chars" icon={<Lock className="w-4 h-4"/>} error={errors.password?.message}
              rightElement={<button type="button" onClick={()=>setShowPw(!showPw)} className="text-stone-400">{showPw?<EyeOff className="w-4 h-4"/>:<Eye className="w-4 h-4"/>}</button>}
              {...register('password',{ required:'Required', minLength:{ value:8, message:'Min 8' }, pattern:{ value:/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*])/, message:'Need uppercase, lowercase, number & special char' } })}/>
            <Input label="Confirm password" type={showPw?'text':'password'} placeholder="Repeat" icon={<Lock className="w-4 h-4"/>} error={errors.confirmPassword?.message}
              {...register('confirmPassword',{ required:'Required', validate: v=>v===pw||'Passwords do not match' })}/>
            <Button type="submit" fullWidth size="lg" loading={isSubmitting}>Create account</Button>
          </form>
        </div>
        <p className="mt-6 text-center text-stone-500 text-sm">
          Have an account?{' '}<Link to="/login" className="text-brand-600 font-semibold">Sign in</Link>
        </p>
      </div>
    </div>
  );
}
