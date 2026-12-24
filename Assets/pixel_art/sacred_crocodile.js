// Draws Petsuchos, the temple's boss: one animation per row, 156x156 frames.
// Usage: node sacred_crocodile.js <output.png> [preview.png]
const {PixelCanvas}=require('./pixel_canvas.js');
const F=156,COLS=8,GROUND=150;
const lerp=(a,b,t)=>a+(b-a)*t;
const along=(list,x)=>{for(let i=1;i<list.length;i++)if(x<=list[i][0]){const [a,b]=[list[i-1],list[i]];return lerp(a[1],b[1],(x-a[0])/(b[0]-a[0]));}return list.at(-1)[1];};
// Heights above the ground, from the tip of the tail to the neck, facing right
const BACK=[[3,5],[22,11],[44,22],[58,33],[72,38],[90,37],[108,31]],BELLY=[[3,2],[22,4],[44,8],[58,7],[90,6],[108,11]];
const HIDE=['0','9','k'];
// jaw: 0 shut to 1 wide. tail: lifts the tail. legs: 'walk', 'swim', 'crouch' or 'limp'
function croc({jaw=0,wave=0,sway=1,lift=0,step=0,legs='walk',hot=false,shut=false,head=0,tail=0,swipe=false}={}){
 const c=new PixelCanvas(F,F),Y=h=>GROUND-1-Math.round(h)-lift;
 const bend=x=>x<56?Math.sin(wave-x*.09)*sway*(56-x)/14+tail*Math.pow((56-x)/53,1.5)*34:0;
 const leg=(x,phase,tone,front)=>{
  let fx=x+Math.sin(step+phase)*7,fy=Math.max(0,Math.cos(step+phase)*4),knee=front?4:-5;
  if(legs==='swim'){fx=x-15;fy=5+Math.sin(step+phase)*2;knee=-6;}if(legs==='crouch'){fx=x+(front?7:-6);fy=0;knee*=2;}if(legs==='limp'){fx=x+(front?10:-10);fy=0;}
  const mx=(x+fx)/2+knee,my=(16+fy)/2+1;c.limb(x,Y(18),mx,Y(my),13,9,tone,false);c.limb(mx,Y(my),fx,Y(fy+2),9,7,tone,false);
  c.rect(Math.round(fx)-4,Y(fy+1),11,2,tone[1]);for(let i=0;i<4;i++)c.px(Math.round(fx)-2+i*3,Y(fy),'S');
  if(front)for(let i=-4;i<5;i++){c.px(fx+i-(legs==='swim'?-3:0),Y(fy+5),i%3?'G':'B');c.px(fx+i-(legs==='swim'?-3:0),Y(fy+4),'g');}};
 leg(68,2.6,['9','k','k'],false);leg(103,.6,['9','k','k'],true);
 for(let x=3;x<=109;x++){const b=bend(x),top=along(BACK,x)+b,low=along(BELLY,x)+b;
  for(let h=Math.round(low);h<=Math.round(top);h++){const t=(h-low)/Math.max(1,top-low);
   let k=t>.9?'0':t>.42?'9':t>.2?'k':x>46?((h+(x>>3))%3?'L':'l'):'k';
   if(t>.42&&t<.86){const row=Math.floor((top-h)/5),col=(x+row*3)%7;if(col===0||Math.round(top-h)%5===4)k='k';else if(col===2&&t>.55)k='0';}
   c.px(x,Y(h),k);}
  // Ridge of plates
  const p=x%7;if(x>6&&p<5){const n=[1,2,3,2,1][p]+(x>30&&x<104?1:0);for(let j=1;j<=n;j++)c.px(x,Y(Math.round(top)+j),j===n?'0':'9');}}
 // Gold bands on the tail, a broad collar on the neck
 for(const x of [26,40])for(let i=0;i<3;i++){const b=bend(x+i),t=along(BACK,x+i)+b,l=along(BELLY,x+i)+b;for(let h=Math.round(l);h<=Math.round(t);h++)c.px(x+i,Y(h),i===1?(h%3?'Y':'B'):'G');}
 leg(60,0,HIDE,false);leg(96,3.4,HIDE,true);
 for(let i=0;i<9;i++){const x=101+i,t=along(BACK,x),l=along(BELLY,x)-1;for(let h=Math.round(l);h<=Math.round(t)+1;h++)c.px(x,Y(h),i===0||i===8?'g':i===4?(h%4<2?'B':'T'):h>t-6?'Y':i%2?'G':((h>>1)%2?'B':'G'));}
 // Head
 const H=h=>Y(h+head),open=jaw*21;
 for(let x=110;x<=147;x++){const t=(x-110)/37,drop=open*.28*t,y=16-t*2-drop;for(let j=0;j<6-t*2;j++)c.px(x,H(y-j),j===0?'9':j>3-t*2?'l':'L');if(jaw>.12&&x>117&&x%4<2){c.px(x,H(y+1),'S');if(x%4===0)c.px(x,H(y+2),'w');}}
 if(jaw>.2)for(let x=108;x<134;x++){const t=(x-110)/40;for(let h=15-open*.28*t;h<17+open*t*.95;h++)c.px(x,H(h),x<116?'r':(h+x)%5?'R':'r');}
 for(let x=108;x<=152;x++){const t=(x-108)/44,rise=open*t,top=(x<125?37-(x-108)*.1:x<133?35.3-(x-125)*1.38:24.2-(x-133)*.09)+rise+(x>145&&x<151?2:0),low=17+rise-(x>144?1:0);
  for(let h=Math.round(low);h<=Math.round(top);h++){const s=(h-low)/Math.max(1,top-low);let k=s>.86?'0':s<.18?'k':'9';if(k==='9'&&(x*5+h*7)%13===0)k='k';if(k==='9'&&(x*3+h*11)%17===0)k='0';c.px(x,H(h),k);}
  if(x>118&&x%4<2){c.px(x,H(Math.round(low)-1),'S');if(x%4===0)c.px(x,H(Math.round(low)-2),'w');}}
 c.rect(147,H(Math.round(open*.92)+25),3,2,'K');
 // Brow, eye and cheek
 c.rect(115,H(39),10,3,'9');c.rect(115,H(40),9,2,'0');
 if(shut)c.rect(117,H(35),6,1,'K');else{c.rect(117,H(37),6,3,'K');c.rect(118,H(37),4,2,hot?'F':'Y');c.rect(120,H(37),1,2,hot?'P':'K');if(hot)c.rect(119,H(37),1,1,'w');}
 // Crown: horns, two plumes and the sun
 const cx=109,base=39;c.rect(cx-5,H(base),11,3,'G');c.rect(cx-5,H(base-2),11,1,'g');for(let i=-4;i<6;i+=3)c.px(cx+i,H(base-1),'B');
 for(let i=0;i<13;i++){const y=Math.pow(i/13,2)*4;for(const s of [-1,1]){c.px(cx+s*i,H(base+2+y),'Y');c.px(cx+s*i,H(base+1+y),'g');}}
 for(const s of [-1,1])for(let j=0;j<20;j++){const w=j>17?1:j<3?1:3;for(let i=0;i<w;i++)c.px(cx+s*(3+i)-(s<0?0:0),H(base+4+j),i===1?'t':j%4===3?'B':'C');}
 for(let i=-5;i<=5;i++)for(let j=-5;j<=5;j++){const d=Math.hypot(i,j);if(d<5.4)c.px(cx+i,H(base+9)+j,d>4.2?'G':i<-1&&j<-1?'P':'R');}
 c.outline('K');
 if(swipe){for(let i=0;i<46;i++){const a=i/46*1.5+.2;for(let w=0;w<3;w++)c.px(44-Math.cos(a-.3)*(40+w),GROUND-3-Math.sin(a)*(30+w),w===1?'w':'S');}}
 return c;
}
const spin=(src,deg,cy)=>{ // turns the drawing nose up around its middle
 const c=new PixelCanvas(F,F),r=deg*Math.PI/180,cos=Math.cos(r),sin=Math.sin(r);
 for(let y=0;y<F;y++)for(let x=0;x<F;x++){const dx=x-78,dy=y-cy,sx=Math.round(78+dx*cos-dy*sin),sy=Math.round(130+dx*sin+dy*cos),k=src.a[sy]&&src.a[sy][sx];if(k)c.a[y][x]=k;}return c;};
const onBack=(src,lift)=>{const c=new PixelCanvas(F,F);src.a.forEach((r,y)=>r.forEach((k,x)=>{const Yy=GROUND-(y-108)-lift;if(k&&Yy>=0&&Yy<=GROUND)c.a[Yy][x]=k;}));return c;};
const seq=(n,f)=>[...Array(n)].map((_,i)=>f(i)),TAU=Math.PI*2;
const ROWS={
 sleep:seq(4,i=>croc({wave:i*.4,sway:.3,legs:'limp',shut:true,head:[-3,-3,-2,-2][i]})),
 idle:seq(4,i=>croc({wave:i*TAU/4,sway:.8,head:[0,1,1,0][i],legs:'walk',step:.5})),
 walk:seq(8,i=>croc({wave:i*TAU/8,step:i*TAU/8,sway:1})),
 bite_windup:seq(3,i=>croc({jaw:[.3,.7,1][i],head:[1,4,6][i],hot:i>0,legs:'crouch',wave:i})),
 bite:seq(3,i=>croc({jaw:[.7,.05,0][i],head:[2,-3,-4][i],hot:true,wave:2+i,step:1})),
 tail_windup:seq(3,i=>croc({tail:[.4,.8,1][i],sway:.3,hot:true,head:-2,legs:'crouch',wave:i})),
 tail:seq(3,i=>croc({tail:[.5,0,-.05][i],sway:.2,hot:true,wave:i,legs:'crouch',swipe:i<2})),
 charge_windup:seq(3,i=>croc({jaw:[.2,.3,.4][i],hot:true,legs:'crouch',head:[-2,-4,-5][i],wave:i*1.5,sway:1.5})),
 charge:seq(6,i=>croc({jaw:.45,hot:true,wave:i*TAU/6,step:i*TAU/6,sway:1.6,head:-3,lift:i%3===1?2:0})),
 dazed:seq(4,i=>croc({jaw:.25,shut:true,legs:'limp',head:[-5,-4,-3,-4][i],wave:i,sway:.4})),
 leap_windup:seq(3,i=>croc({hot:true,jaw:.15,legs:'crouch',head:[3,6,8][i],wave:i*2,sway:1.4})),
 leap:seq(3,i=>spin(croc({jaw:[.9,1,.6][i],hot:true,legs:'swim',wave:i*2,sway:1.5,step:i}),80,84)),
 fall:seq(4,i=>spin(croc({jaw:.2,legs:'swim',wave:i,sway:1.2,step:i}),[58,34,14,0][i],[92,104,118,130][i])),
 swim:seq(6,i=>croc({legs:'swim',wave:i*TAU/6,step:i*TAU/6,sway:2})),
 surge:seq(4,i=>croc({legs:'swim',wave:i*TAU/4,sway:2.4,jaw:.75,hot:true})),
 recover:seq(4,i=>croc({jaw:[0,.12,.15,.05][i],head:[-4,-5,-4,-3][i],wave:i*.6,sway:.5,legs:'crouch'})),
 roar:seq(4,i=>croc({jaw:[.4,.9,1,.95][i],head:[3,8,9,8][i],hot:true,wave:i*2,sway:1.4,legs:'crouch'})),
 death:seq(5,i=>i<2?croc({jaw:[.8,.4][i],shut:true,wave:i*2,sway:1.5,lift:[4,2][i],legs:'limp'}):croc({jaw:[.25,.1,0][i-2],shut:true,head:[-4,-6,-6][i-2],legs:'limp',sway:.2}))};
const sheet=new PixelCanvas(F*COLS,F*Object.keys(ROWS).length);
Object.values(ROWS).forEach((frames,r)=>frames.forEach((f,i)=>sheet.stamp(f,i*F,r*F)));
sheet.save(process.argv[2]);
if(process.argv[3])for(const [n,part] of [Object.values(ROWS).slice(0,9),Object.values(ROWS).slice(9)].entries()){const p=new PixelCanvas(F*4,90*part.length);
 part.forEach((fr,r)=>fr.slice(0,4).forEach((f,i)=>f.a.forEach((row,y)=>row.forEach((k,x)=>{const py=r*90+y-62;if(k&&py>=0&&py<p.h)p.a[py][i*F+x]=k;}))));p.save(process.argv[3].replace('.png',n+'.png'),{scale:2,background:'1f3336'});}
Object.entries(ROWS).forEach(([n,f],r)=>console.log(n,r,f.length));
