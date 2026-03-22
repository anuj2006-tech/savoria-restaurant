import{g as y,r as _}from"./index-CBjGOJVv.js";/**
 * @license lucide-react v0.316.0 - ISC
 *
 * This source code is licensed under the ISC license.
 * See the LICENSE file in the root directory of this source tree.
 */const g=y("Loader2",[["path",{d:"M21 12a9 9 0 1 1-6.219-8.56",key:"13zald"}]]);/**
 * @license lucide-react v0.316.0 - ISC
 *
 * This source code is licensed under the ISC license.
 * See the LICENSE file in the root directory of this source tree.
 */const R=y("XCircle",[["circle",{cx:"12",cy:"12",r:"10",key:"1mglay"}],["path",{d:"m15 9-6 6",key:"1uzhvr"}],["path",{d:"m9 9 6 6",key:"z0biqf"}]]),p="https://checkout.razorpay.com/v1/checkout.js",z=()=>new Promise(r=>{if(document.querySelector(`script[src="${p}"]`)){r(!0);return}const a=document.createElement("script");a.src=p,a.onload=()=>r(!0),a.onerror=()=>r(!1),document.body.appendChild(a)}),w=()=>({openCheckout:_.useCallback(async({razorpayOrderId:a,amountPaise:l,currency:s="INR",keyId:h,prefill:o={},description:u="DineFlow Restaurant Order",onSuccess:c,onFailure:t,onDismiss:d})=>{if(!await z()){t==null||t({message:"Failed to load Razorpay SDK. Check your internet connection."});return}const k={key:h||void 0,amount:l,currency:s,name:"DineFlow Restaurant",description:u,order_id:a,image:"/logo.png",prefill:{name:o.name||"",email:o.email||"",contact:o.contact||""},theme:{color:"#ea580c"},config:{display:{blocks:{utib:{name:"Pay via UPI",instruments:[{method:"upi"}]},other:{name:"Other payment methods",instruments:[{method:"card"},{method:"netbanking"},{method:"wallet"}]}},sequence:["block.utib","block.other"],preferences:{show_default_blocks:!1}}},handler:e=>{c==null||c({razorpay_order_id:e.razorpay_order_id,razorpay_payment_id:e.razorpay_payment_id,razorpay_signature:e.razorpay_signature})},modal:{ondismiss:()=>{d==null||d()},confirm_close:!0,escape:!1,animation:!0,backdropclose:!1}},n=new window.Razorpay(k);n.on("payment.failed",e=>{var m,i;t==null||t({code:e.error.code,description:e.error.description,reason:e.error.reason,orderId:(m=e.error.metadata)==null?void 0:m.order_id,paymentId:(i=e.error.metadata)==null?void 0:i.payment_id})}),n.open()},[])});export{g as L,R as X,w as u};
