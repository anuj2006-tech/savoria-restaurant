import React,{createContext,useContext,useReducer,useEffect,useCallback} from 'react';
import { authApi } from '../api';
import toast from 'react-hot-toast';
const AuthContext=createContext(null);
const r=(s,a)=>{switch(a.type){case'LOADING':return{...s,isLoading:a.v};case'LOGIN':return{...s,...a.p,isAuthenticated:true,isLoading:false};case'LOGOUT':return{user:null,accessToken:null,refreshToken:null,isAuthenticated:false,isLoading:false};case'UPDATE_USER':return{...s,user:a.u};default:return s;}};
export const AuthProvider=({children})=>{
  const [state,dispatch]=useReducer(r,{user:null,accessToken:localStorage.getItem('accessToken'),refreshToken:localStorage.getItem('refreshToken'),isAuthenticated:false,isLoading:true});
  const save=(at,rt)=>{localStorage.setItem('accessToken',at);localStorage.setItem('refreshToken',rt);};
  const clear=()=>{localStorage.removeItem('accessToken');localStorage.removeItem('refreshToken');};
  const logout=useCallback(async()=>{ try{await authApi.logout();}catch{} clear();dispatch({type:'LOGOUT'});},[] );
  useEffect(()=>{
    (async()=>{
      if(!localStorage.getItem('accessToken')) return dispatch({type:'LOADING',v:false});
      try{ const {data}=await authApi.getMe(); dispatch({type:'LOGIN',p:{user:data.data.user,accessToken:localStorage.getItem('accessToken'),refreshToken:localStorage.getItem('refreshToken')}}); }
      catch{ clear();dispatch({type:'LOADING',v:false}); }
    })();
  },[]);
  useEffect(()=>{ const h=()=>{clear();dispatch({type:'LOGOUT'});toast.error('Session expired.');}; window.addEventListener('auth:logout',h); return()=>window.removeEventListener('auth:logout',h); },[]);
  const login=useCallback(async p=>{const{data}=await authApi.login(p);save(data.data.accessToken,data.data.refreshToken);dispatch({type:'LOGIN',p:{user:data.data.user,accessToken:data.data.accessToken,refreshToken:data.data.refreshToken}});},[]);
  const signup=useCallback(async p=>{const{data}=await authApi.signup(p);save(data.data.accessToken,data.data.refreshToken);dispatch({type:'LOGIN',p:{user:data.data.user,accessToken:data.data.accessToken,refreshToken:data.data.refreshToken}});},[]);
  return <AuthContext.Provider value={{...state,login,signup,logout,updateUser:u=>dispatch({type:'UPDATE_USER',u})}}>{children}</AuthContext.Provider>;
};
export const useAuth=()=>{const c=useContext(AuthContext);if(!c)throw new Error('useAuth must be inside AuthProvider');return c;};
