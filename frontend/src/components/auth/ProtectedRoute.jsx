import React from 'react';
import { Navigate,useLocation } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
const Spinner=()=><div className="min-h-screen flex items-center justify-center"><div className="w-10 h-10 border-4 border-brand-200 border-t-brand-600 rounded-full animate-spin"/></div>;
const ROLE_HOME={admin:'/admin',staff:'/staff',customer:'/customer'};
export const ProtectedRoute=({children,allowedRoles})=>{
  const{isAuthenticated,isLoading,user}=useAuth();const location=useLocation();
  if(isLoading)return<Spinner/>;
  if(!isAuthenticated)return<Navigate to="/login" state={{from:location}} replace/>;
  if(allowedRoles&&!allowedRoles.includes(user?.role))return<Navigate to={ROLE_HOME[user?.role]||'/'} replace/>;
  return children;
};
export const PublicOnlyRoute=({children})=>{
  const{isAuthenticated,isLoading,user}=useAuth();
  if(isLoading)return<Spinner/>;
  if(isAuthenticated&&user)return<Navigate to={ROLE_HOME[user.role]||'/'} replace/>;
  return children;
};
const ROLE_HOME2={admin:'/admin',staff:'/staff',customer:'/customer'};
