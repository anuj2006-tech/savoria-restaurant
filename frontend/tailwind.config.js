export default {
  content:['./index.html','./src/**/*.{js,jsx}'],
  theme:{ extend:{
    fontFamily:{ sans:['Plus Jakarta Sans','system-ui','sans-serif'], display:['Playfair Display','serif'] },
    colors:{ brand:{ 50:'#fff7ed',100:'#ffedd5',200:'#fed7aa',300:'#fdba74',400:'#fb923c',500:'#f97316',600:'#ea580c',700:'#c2410c',800:'#9a3412',900:'#7c2d12' } },
    animation:{ 'fade-in':'fadeIn .4s ease-out', 'slide-up':'slideUp .4s ease-out' },
    keyframes:{ fadeIn:{from:{opacity:'0'},to:{opacity:'1'}}, slideUp:{from:{opacity:'0',transform:'translateY(16px)'},to:{opacity:'1',transform:'translateY(0)'}} },
  }},
};
