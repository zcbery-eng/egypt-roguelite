// Draws Anubis: one animation per row, 240x128 frames, facing right.
// Usage: node anubis.js <output.png> [preview.png]
const {PixelCanvas}=require('./pixel_canvas.js');
const FW=240,FH=128,GROUND=120,CX=110,COLS=6; // the body is drawn around x=110, feet on y=120
const SKIN=['E','D','d'],DARK=['D','d','d'],GOLD=['Y','G','g'],DULL=['G','g','z'];
const HEAD=[
 '......dE.....dE...........','......dE.....dE...........','.....dDE....dDE...........','.....dGE....dGE...........',
 '.....dGE....dGE...........','.....dGDE...dGDE..........','.....dGDE...dGDE..........','.....dGDE...dGDE..........',
 '.....dGDDEEEdGDE..........','.....dDDDDDDDDDEE.........','....gGGYYGDDDDDDEE........','...gBBGGYYGDDDDDDDE.......',
 '...gGGGBGGYDDGGGDDDEE.....','...gBBGBBGYDGTwTGDDDDEE...','...gGGGBGGYDDGGGDDDDDDDEE.','...gBBGBBGYDDDDDDDDDDDDDKK',
 '...gGGGBGGYdDDDDDDDDDDDDKK','...gBBGBBGYddDDDdKKKKKKKK.','...gGGGBGGYdddDDDDDDDDD...','...gBBGBBGYddddddddd......',
 '...gGGGBGGYddd............','...gBBGBBGY...............','...gGGGBGGY...............','....BBGBBG................'];
const TORSO=['..ddDDDDDDDDDDDEE...','.dddDDDDDDDDDDDDEE..','.dddDDDDDdDDDDDDEE..','.dddDDDDDdDDDDDDEE..','.ddddDDDddDDDDDDE...','..ddddddddddDDDEE...',
 '..dddDDDDdDDDDDE....','...ddDDDDdDDDDDE....','...dddDDDdDDDDE.....','...dddddddddDDE.....','...dddDDDdDDDDE.....','....ddDDDdDDDDE.....','....dddddddddDE.....','....ddDDDdDDDDE.....','....ddDDDdDDDEE.....'];
const COLLAR=['...gGYGYGYGYGYGYG...','..gGBTBTBTBTBTBTGG..','.gGYGYGYGYGYGYGYGGG.','.gGBBtBBtBBtBBtBBGG.','..gGGGGGGYYGGGGGGG..','....gGGGGYYGGGG.....'];
const KILT=['...gGGGGYTTYGGGGG...','...gGGGGYTTYGGGGG...','...lLLWWGYYGWWWWH...','..lLLLWWBGGBWWLWH...','..lLLLWWBYYBWWLWWH..','..lLlLWWBGGBWWLWWH..','.lLLlLWWBYYBWWLLWH..','.lLLlLWWBGGBWWLLWWH.','.lLLlLLWBYYBWWLLWWH.','.lLllLLWBGGBWLLLWWH.','lLLllLLWBYYBWLLLWWWH','lLLllLLWBGGBWLLLLWWH','gGGGGGGGBYYBGGGGGGGY','........BGGB........','........gYYg........'];
const mix=(a,b,t)=>a+(b-a)*t;

function leg(c,[hx,hy],[fx,fy],near){
 const ay=fy-3,L=18.2,dx=fx-hx,dy=ay-hy,len=Math.hypot(dx,dy)||1,bend=Math.sqrt(Math.max(0,L*L-len*len/4)),kx=(hx+fx)/2+dy/len*bend,ky=(hy+ay)/2-dx/len*bend;
 const skin=near?SKIN:DARK;c.limb(hx,hy,kx,ky,9,7,skin,false);c.limb(kx,ky,fx,ay,7,5,skin,false);
 c.limb(mix(kx,fx,.3),mix(ky,ay,.3),fx,ay,7,6,near?GOLD:DULL,false);c.rect(Math.round(kx)-3,Math.round(ky)-2,7,4,near?'G':'g');c.rect(Math.round(kx)-1,Math.round(ky)-1,2,2,near?'T':'t');
 c.rect(Math.round(fx)-4,fy-2,near?13:11,3,near?'D':'d');c.rect(Math.round(fx)+3,fy-2,near?6:4,1,near?'E':'D');
}
// A long black shaft banded with gold, ending in a curved blade. (hx, hy) is the front hand.
function staff(c,hx,hy,deg,{grip=40,length=84,glow=0}={}){
 const a=deg*Math.PI/180,cs=Math.cos(a),sn=Math.sin(a),put=(x,y,k)=>c.px(hx+x*cs-y*sn,hy+x*sn+y*cs,k),tip=length-grip;
 for(let x=-grip;x<=tip-24;x+=.4)for(let y=-1.2;y<=1.2;y+=.4)put(x,y,x<3-grip?'Y':Math.floor((x+grip)/9)%3===2?'G':y<0?'E':'d');
 for(let y=-4;y<=4;y+=.4)for(let x=tip-26;x<=tip-23;x+=.4)put(x,y,Math.abs(y)<1.5?'T':'G');
 // The blade curves toward its cutting edge, below the shaft
 for(let x=0;x<=26;x+=.3){const t=x/26,mid=-3.5*Math.sin(t*2.6)+t*t*5,half=t<.12?2:4.2*Math.pow(1-t,.55)+.3;
  for(let y=-half;y<=half;y+=.3)put(tip-23+x,mid+y,y>half-1.3?(glow?'F':'w'):y>0?(glow?'P':'H'):y<1-half?'g':'G');}
}
const tipOf=(hx,hy,deg,out)=>[hx+out*Math.cos(deg*Math.PI/180),hy+out*Math.sin(deg*Math.PI/180)];
// Everything is relative to the standing pose. x: lean at the chest, y: crouch.
function draw({x=0,y=0,headX=0,headY=0,near=[117,120],far=[101,120],hand=[128,72],blade=-90,grip=48,far_grip=-16,farHand=null,sway=0,glow=0,arc=null,fade=0,streak=0,feet=GROUND,eye='T',kneel=false,down=false}={}){
 const c=new PixelCanvas(FW,FH,0,0,down?FH:GROUND),hip=x*.4;
 const behind=farHand||tipOf(hand[0],hand[1],blade,far_grip),sx=101+x,sy=53+y,ex=mix(sx,behind[0],.5)-3,ey=mix(sy,behind[1],.5)+4;
 // Lapis sash trailing behind
 for(let i=0;i<30;i++){const w=6-i/10;for(let j=0;j<w;j++)c.px(102+hip-i*.55-sway*i/16-j,74+y+i*.95+Math.sin(i/4+sway)*1.5+j*.3,j<2?'B':'b');}
 c.limb(sx,sy,ex,ey,7,6,DARK,false);c.limb(ex,ey,...behind,6,5,DARK,false);
 leg(c,[105+hip,84+y],far,false);
 if(kneel){c.limb(114+hip,86+y,126+hip,GROUND-14,10,8,SKIN,false);c.limb(126+hip,GROUND-14,124+hip,GROUND-3,7,6,GOLD,false);c.rect(120+hip,GROUND-2,13,3,'D');}
 else leg(c,[114+hip,84+y],near,true);
 c.map(100,55+y,TORSO,j=>x*(1-.6*j/15));
 c.map(100,69+y,KILT,j=>hip+sway*j/16);
 c.map(100,50+y,COLLAR,()=>x);
 c.map(99+x+headX,27+y+headY,HEAD.map(r=>r.replace('TwT',eye==='shut'?'KKK':eye==='P'?'FwF':'TwT')));
 staff(c,hand[0],hand[1],blade,{grip,glow});
 const ax=116+x,ay=54+y,up=hand[1]<ay,bx=mix(ax,hand[0],.5)+(up?4:-3),by=mix(ay,hand[1],.5)+(up?3:5);
 c.limb(ax,ay,bx,by,8,7,SKIN,false);c.limb(bx,by,...hand,6,5,SKIN,false);
 c.limb(mix(bx,hand[0],.35),mix(by,hand[1],.35),mix(bx,hand[0],.8),mix(by,hand[1],.8),7,6,GOLD,false);c.limb(mix(ax,bx,.35),mix(ay,by,.35),mix(ax,bx,.55),mix(ay,by,.55),9,9,GOLD,false);
 c.rect(hand[0]-2,hand[1]-2,5,5,'D');c.rect(hand[0]-2,hand[1]-2,5,1,'E');
 c.outline('K');
 // The arc or line the blade just travelled, matching the attack's reach
 if(arc){const {from,to,r:R=96,px=106,py=76,squash=.45,thick=22}=arc,n=Math.abs(to-from)/.3;
  for(let i=0;i<=n;i++){const f=i/n,q=(from+(to-from)*f)*Math.PI/180,w=(fade?.45:1)*thick*Math.pow(f,.7);for(let r=R-w;r<=R;r+=.4){const X=Math.round(px+r*Math.cos(q)),Y=Math.round(py+r*squash*Math.sin(q));if(fade&&((X+Y)&1))continue;c.px(X,Y,r>R-2?'w':r>R-w*.4?'H':'G');}}}
 if(streak)for(let i=0;i<110;i++)for(let j=-6;j<=6;j++){const f=i/110,half=6*Math.sin(Math.PI*Math.min(1,.15+f*.85));if(Math.abs(j)>half||Math.abs(j)<2||(streak===2&&((i+j)&1))||(f<.5&&(i&1)))continue;c.px(96+i,91+j,Math.abs(j)>half-1.2?'w':'H');}
 return c;
}
const stride=[14,8,1,-6,-13,-6,2,9],lift=[0,0,0,0,0,5,7,4];
const walk=[...Array(6)].map((_,n)=>{const i=n*8/6,at=a=>{const k=Math.floor(i+a)%8,t=i%1;return k;},p=at(0),q=at(4),bob=[1,0,-1,1,0,-1][n];
 return {x:3,y:bob,near:[112+stride[p],120-lift[p]],far:[106+stride[q],120-lift[q]],hand:[129,75+bob],blade:-68,sway:4+Math.sin(n)*2};});
const THRUST={x:16,y:12,headX:4,near:[136,120],far:[84,120],hand:[150,91],blade:0,grip:28,far_grip:-22,sway:12,eye:'P'};
const DIVE={x:4,y:-4,headY:3,near:[116,108],far:[104,102],hand:[125,74],blade:90,grip:40,far_grip:-20,sway:-6,down:true};
const ROWS={
 idle:[{},{y:1},{y:2,headY:1},{y:1}],
 walk,
 sweep_windup:[{x:-3,y:3,hand:[116,66],blade:-130,near:[122,120]},{x:-7,y:6,headX:2,hand:[100,68],blade:-165,far_grip:14,near:[126,120],far:[95,120],sway:-4},{x:-8,y:7,headX:3,hand:[96,70],blade:-172,far_grip:14,near:[127,120],far:[94,120],sway:-5,glow:1,eye:'P'}],
 sweep:[{x:8,y:9,headX:2,near:[128,120],far:[90,120],hand:[140,84],blade:12,grip:36,sway:10,arc:{from:-85,to:28}},{x:10,y:10,headX:2,near:[128,120],far:[90,120],hand:[136,92],blade:32,grip:36,sway:6,arc:{from:-60,to:40},fade:1}],
 back_windup:[{x:9,y:9,near:[128,120],far:[90,120],hand:[132,92],blade:42,grip:36},{x:8,y:9,near:[128,120],far:[90,120],hand:[126,92],blade:60,grip:36,glow:1,eye:'P'}],
 back_sweep:[{x:2,y:6,near:[126,120],far:[92,120],hand:[136,74],blade:-28,grip:36,sway:-8,arc:{from:60,to:-50}},{x:-1,y:5,near:[126,120],far:[92,120],hand:[130,62],blade:-62,grip:36,sway:-4,arc:{from:10,to:-60},fade:1}],
 thrust_windup:[{x:-4,y:6,hand:[118,84],blade:-20,grip:30,near:[122,120],far:[94,120]},{x:-10,y:11,headX:4,hand:[104,88],blade:-3,grip:26,near:[126,120],far:[88,120],sway:-4},{x:-12,y:13,headX:6,hand:[98,90],blade:0,grip:24,near:[128,120],far:[86,120],sway:-6,glow:1,eye:'P'}],
 thrust:[{...THRUST,streak:1},{...THRUST,streak:2,sway:14}],
 hang:[{...DIVE,y:-8,hand:[125,60],near:[120,98],far:[108,94]},{...DIVE,y:-8,hand:[125,56],near:[122,96],far:[110,92],glow:1,eye:'P'}],
 plunge:[{...DIVE,glow:1,eye:'P',sway:-14},{...DIVE,glow:1,eye:'P',sway:-10}],
 stuck:[{x:10,y:19,headY:2,near:[128,120],far:[92,120],hand:[132,88],blade:78,grip:40,far_grip:-14,sway:4},{x:10,y:21,headY:4,near:[128,120],far:[92,120],hand:[132,90],blade:78,grip:40,far_grip:-14},{x:6,y:12,headY:2,near:[126,120],far:[94,120],hand:[130,84],blade:84,grip:40,far_grip:-14}],
 recover:[{x:12,y:12,headY:2,near:[130,120],far:[90,120],hand:[142,92],blade:16,grip:34,far_grip:-18},{x:10,y:14,headY:4,near:[128,120],far:[92,120],hand:[138,94],blade:20,grip:36},{x:5,y:7,headY:2,near:[122,120],far:[96,120],hand:[132,84],blade:-30,grip:42}],
 judge:[{y:2,hand:[126,64],farHand:[84,64]},{y:-1,hand:[126,52],farHand:[78,44],headY:-1,sway:4},{y:-1,hand:[126,50],farHand:[76,38],headY:-1,sway:8,eye:'P',glow:1}],
 yield:[{x:-5,y:4,headX:-3,near:[122,120],far:[94,120],hand:[128,74],blade:-80},{x:4,y:14,headY:3,far:[92,120],hand:[132,82],blade:-88,grip:38,near:[124,120]},{x:8,y:21,headX:2,headY:6,far:[88,118],hand:[136,88],blade:-90,grip:32,kneel:true,eye:'shut',farHand:[114,88]}]};
const names=Object.keys(ROWS),sheet=new PixelCanvas(FW*COLS,FH*names.length);
names.forEach((n,r)=>ROWS[n].forEach((p,i)=>sheet.stamp(draw(p),i*FW,r*FH)));
sheet.save(process.argv[2]);
names.forEach((n,r)=>console.log(`&"${n}": Vector2i(${r}, ${ROWS[n].length}),`));
if(process.argv[3])sheet.save(process.argv[3],{background:'1a1722'});
