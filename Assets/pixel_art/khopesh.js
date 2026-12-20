// Grip, shaft and a broad sickle blade whose cutting edge leads the swing
// `flip` is -1 for upward swings.
function khopesh(c,hx,hy,deg,flip=1){
 const a=deg*Math.PI/180,cs=Math.cos(a),sn=Math.sin(a),put=(x,y0,k,y=y0*flip)=>c.px(hx+x*cs-y*sn,hy+x*sn+y*cs,k);
 for(let x=-5;x<=2;x+=.4)for(let y=-.6;y<=.6;y+=.4)put(x,y,x<-4?'G':'r');
 for(let x=2;x<=10;x+=.4)for(let y=-.7;y<=.7;y+=.35)put(x,y,y<0?'z':'Z');
 for(let y=-2;y<=2;y+=.4)put(3,y,'G');
 const P=[[9,0],[14,8],[25,9],[28,-4]];
 for(let t=0;t<=1;t+=.01){const u=1-t,w=[u*u*u,3*u*u*t,3*u*t*t,t*t*t],d=[-3*u*u,3*u*u-6*u*t,6*u*t-3*t*t,3*t*t];
  let x=0,y=0,dx=0,dy=0;P.forEach(([px,py],i)=>{x+=w[i]*px;y+=w[i]*py;dx+=d[i]*px;dy+=d[i]*py;});
  const n=Math.hypot(dx,dy),half=t<.75?1+1.5*Math.min(1,t/.35):2.5*(1-t)/.25;
  for(let s=-half;s<=half;s+=.3)put(x-dy/n*s,y+dx/n*s,s>half-1.1?'H':s<-half+1?'z':'Z');}
}
module.exports={khopesh};
