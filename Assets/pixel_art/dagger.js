// A short, straight blade with a lapis grip. (hx, hy) is the hand.
function dagger(c,hx,hy,deg,dull=false){
 const a=deg*Math.PI/180,cs=Math.cos(a),sn=Math.sin(a),put=(x,y,k)=>c.px(hx+x*cs-y*sn,hy+x*sn+y*cs,k);
 const [edge,blade,guard]=dull?['Z','z','g']:['H','Z','G'];
 for(let x=-4;x<=2;x+=.4)for(let y=-.6;y<=.6;y+=.4)put(x,y,x<-3?guard:dull?'b':'B');
 for(let x=3;x<=15;x+=.3){const half=x<11?1.5:1.5*(15.5-x)/4.5;for(let y=-half;y<=half;y+=.3)put(x,y,y<-.3?edge:blade);}
 for(let y=-2.4;y<=2.4;y+=.4)put(3,y,guard);
}
module.exports={dagger};
