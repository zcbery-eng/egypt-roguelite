// Draws the crocodile's sprite sheet: one animation per row, 96x40 frames.
// Usage: node crocodile.js <output.png> [preview.png]
const {PixelCanvas}=require('./pixel_canvas.js');
const FW=96,FH=40,COLS=8,GROUND=35;
const lerp=(a,b,t)=>a+(b-a)*t,smooth=t=>t*t*(3-2*t);
// Height of the back and belly above the ground along the body, facing right
const BACK=[[3,6],[14,8],[30,12],[42,15],[54,14],[62,14]],BELLY=[[3,4],[14,4],[30,3],[42,1],[54,1],[62,3]];
const along=(list,x)=>{for(let i=1;i<list.length;i++)if(x<=list[i][0]){const [a,b]=[list[i-1],list[i]];return lerp(a[1],b[1],(x-a[0])/(b[0]-a[0]));}return list.at(-1)[1];};
// jaw: 0 shut to 1 wide. wave: swimming phase. lift: raises the whole body. stretch: legs back.
function croc({jaw=0,wave=0,sway=1,lift=0,stretch=0,step=0,hot=false,dead=false,head=0}={}){
 const c=new PixelCanvas(FW,FH),Y=h=>GROUND-1-Math.round(h)-lift;
 const bend=x=>x<36?Math.sin(wave-x*.13)*sway*(36-x)/11:0;
 const leg=(x,phase,k)=>{const swing=stretch?-5*stretch:Math.round(Math.sin(step+phase)*3);c.limb(x,Y(6),x+swing,Y(stretch?3:1),5,3,k,false);c.rect(x+swing-1,Y(stretch?3:0),5,1,k[2]);};
 leg(35,2.6,['9','k','k']);leg(55,.6,['9','k','k']);
 for(let x=3;x<=62;x++){const top=along(BACK,x)+bend(x),low=along(BELLY,x)+bend(x);
  for(let h=Math.round(low);h<=Math.round(top);h++){const t=(h-low)/Math.max(1,top-low);
   let k=t>.86?'0':t>.45?'9':t>.22?'k':x>26?'L':'k';if(k==='9'&&(x*3+h*5)%11===0)k='k';c.px(x,Y(h),k);}
  if(x%4<2&&x>5)c.px(x,Y(Math.round(top)+1),x%4?'9':'0');}
 leg(38,0,['0','9','k']);leg(58,3.4,['0','9','k']);
 // Gold collar with lapis
 for(let h=2;h<=15;h++){c.px(59,Y(h),h%4===1?'B':'G');c.px(60,Y(h),h%4===1?'B':h>9?'Y':'G');c.px(61,Y(h),'g');}
 // Head: lower jaw, upper jaw, skull
 const H=h=>Y(h+head),open=jaw*9;
 for(let x=64;x<=89;x++){const t=(x-64)/25,drop=open*.35*t,y=5-drop;c.px(x,H(y),'9');c.px(x,H(y-1),'L');if(t<.7)c.px(x,H(y-2),'k');if(x%4===0&&x>69&&jaw>.15)c.px(x,H(y+1),'S');}
 for(let x=62;x<=92;x++){const t=(x-62)/30,rise=open*t,top=(x<72?13-(x-62)*.15:11-(x-72)*.16)+rise,low=7+rise;
  for(let h=Math.round(low);h<=Math.round(top);h++)c.px(x,H(h),h>=Math.round(top)?'0':h<=Math.round(low)?'k':'9');
  if(x%4===2&&x>69)c.px(x,H(Math.round(low)-1),'S');}
 if(jaw>.25)for(let x=64;x<78;x++){const t=(x-64)/25;for(let h=6;h<7+open*t;h++)c.px(x,H(h),x<70?'r':'R');}
 const nose=open+7.5;c.rect(89,H(nose+2),3,2,'0');c.px(91,H(nose+1),'k');
 c.rect(66,H(17),6,6,'9');c.rect(66,H(17),5,1,'0');
 if(dead){c.px(68,H(16),'K');c.px(70,H(16),'K');c.px(69,H(15),'K');c.px(68,H(14),'K');c.px(70,H(14),'K');}
 else{c.rect(68,H(16),3,2,hot?'F':'Y');c.px(70,H(16),hot?'P':'K');c.px(70,H(15),hot?'P':'K');}
 c.outline('K');return c;
}
// Lies in wait: a murky shape, with only eyes and nostrils above the surface
function hidden(i){
 const body=croc({wave:i*1.57,sway:.5,lift:4}),c=new PixelCanvas(FW,FH);const bob=[0,0,1,1][i];
 body.a.forEach((r,y)=>r.forEach((k,x)=>{if(k&&y+bob<=GROUND&&(x>63||y>GROUND-16))c.a[y+bob][x]=y<=GROUND-17&&x>63?k:k==='K'?'U':'0YSAG'.includes(k)?'M':'9BL'.includes(k)?'O':'Q';}));
 return c;
}
function onBack(lift,i){const src=croc({dead:true,lift:0}),c=new PixelCanvas(FW,FH);src.a.forEach((r,y)=>r.forEach((k,x)=>{const Y=GROUND-(y-14)-lift;if(k&&Y>=0&&Y<=GROUND)c.a[Y][x]=k==='k'?'L':k;}));return c;}
const seq=(n,f)=>[...Array(n)].map((_,i)=>f(i));
const ROWS={
 idle:seq(4,hidden),
 walk:seq(8,i=>croc({wave:i*Math.PI/4,step:i*Math.PI/4,sway:1.2})),
 windup:seq(4,i=>croc({jaw:[.25,.6,.9,1][i],wave:-i*.4,sway:1.4,head:[0,1,2,2][i],hot:i>0})),
 strike:seq(4,i=>croc({jaw:[1,.9,.5,0][i],wave:i*1.6,sway:1.6,lift:2,stretch:1,hot:true})),
 recover:seq(4,i=>croc({jaw:[0,.2,.1,0][i],wave:i*.8,sway:.6,step:i*.8,head:[-1,-2,-2,-1][i]})),
 stagger:seq(3,i=>croc({jaw:[.8,.6,.3][i],wave:i*2,sway:1.6,lift:[4,3,1][i],head:[2,1,0][i],stretch:.6})),
 death:seq(5,i=>i<2?croc({jaw:[.9,.5][i],lift:[5,4][i],wave:i*2,sway:1.6,dead:true}):onBack([6,3,1][i-2],i))};
const sheet=new PixelCanvas(FW*COLS,FH*Object.keys(ROWS).length);
Object.values(ROWS).forEach((frames,r)=>frames.forEach((f,i)=>sheet.stamp(f,i*FW,r*FH)));
sheet.save(process.argv[2]);
if(process.argv[3])sheet.save(process.argv[3],{scale:3,background:'1f3336'});
