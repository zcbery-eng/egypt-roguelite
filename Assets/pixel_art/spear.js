// A long shaft with a leaf-shaped bronze head and a turquoise ribbon.
// (hx, hy) is the hand; `grip` is how much of the shaft is behind it.
const LENGTH=56;
function spear(c,hx,hy,deg,grip=22,length=LENGTH){
 const a=deg*Math.PI/180,cs=Math.cos(a),sn=Math.sin(a),tip=length-grip,put=(x,y,k)=>c.px(hx+x*cs-y*sn,hy+x*sn+y*cs,k);
 for(let x=-grip;x<=tip-10;x+=.4)for(let y=-.7;y<=.7;y+=.35)put(x,y,x<2-grip?'G':y<0?'L':'l');
 for(let x=tip-16;x<=tip-13;x+=.4)for(let y=-1.2;y<=1.2;y+=.4)put(x,y,x<tip-14?'t':'C');
 for(let y=-2;y<=2;y+=.4)put(tip-11,y,'G');
 for(let x=tip-10;x<=tip;x+=.25){const t=(x-tip+10)/10,half=t<.3?1+t*6:2.8*(1-t)/.7;for(let y=-half;y<=half;y+=.25)put(x,y,Math.abs(y)<.4?'z':y<0?'H':'Z');}
}
module.exports={spear,LENGTH};
