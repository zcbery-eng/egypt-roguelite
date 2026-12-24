// Draws the player's sprite sheet: one animation per row, 128x104 frames.
// Usage: node player.js <khopesh|daggers|spear> <output.png> [preview.png]
// Every weapon has its own sheet with the same rows and frame counts.
const {PixelCanvas}=require('./pixel_canvas.js');
const {khopesh}=require('./khopesh.js');
const {dagger}=require('./dagger.js');
const {spear,LENGTH}=require('./spear.js');
const WEAPON=process.argv[2];
if(!['khopesh','daggers','spear'].includes(WEAPON))throw new Error('Choose khopesh, daggers or spear');
const {HEAD}=require('./jackal_mask.js');
const FW=128,FH=104,TOP=16,COLS=8,GROUND=62,CX=36; // the body is drawn around x=36, feet on y=62
const SKIN=['N','N','n'],DARK=['n','m','m'],GOLD=['Y','G','g'],DULL=['g','g','z'];
const TORSO=['...nNNNNNNNNN..','..nnNNNNnNNNNN.','..nnNNNNnNNNNN.','..nnnNNnnnNNN..','...nnnNNNnNN...','...nnNNnNnNN...','...nnnNNnNNN...','....nnNNnNN....','....nnNNNNN....'];
const COLLAR=['...gGYGYGYGYG..','..gGBTBTBTBTGG.','..gGGGGYGGGGGG.','....gGGGGGGG...'];
const KILT=['...gGGYTTYGGG...','...gGGGTTGGGG...','...bBBGYYGBBBB..','...bBBGTYGBBBB..','..bbBBGYYGBBBBB.','..bbBbGTYGBbBBB.','..bbBbGYYGBbBBB.','..gGGGGTYGGGGGG.','......GYYG......','.......GG.......'];
const mix=(a,b,t)=>a+(b-a)*t;
const noise=(x,y)=>{const v=Math.sin(x*12.9898+y*78.233)*43758.5453;return v-Math.floor(v);};

function leg(c,[hx,hy],[fx,fy],near){
 const ax=fx,ay=fy-2,L=7,dx=ax-hx,dy=ay-hy,len=Math.hypot(dx,dy)||1,bend=Math.sqrt(Math.max(0,L*L-len*len/4));
 const kx=(hx+ax)/2+dy/len*bend,ky=(hy+ay)/2-dx/len*bend,skin=near?SKIN:DARK;
 c.limb(hx,hy,kx,ky,6,5,skin,false);c.limb(kx,ky,ax,ay,5,4,skin,false);
 c.limb(mix(kx,ax,.35),mix(ky,ay,.35),ax,ay,5,4,near?GOLD:DULL,false); // greave
 c.rect(Math.round(fx)-2,fy-1,near?8:7,2,near?'n':'m');if(near){c.px(fx-1,fy-1,'G');c.px(fx+2,fy-1,'G');}
}
// Two scarf tails. slope: how steeply they hang (negative flies upward).
function scarf(c,x0,y0,{slope=.5,phase=0,length=22,wave=2}){
 const at=(x,p)=>wave*Math.min(1,x/6)*Math.sin(x/3.2-p);
 for(let x=0;x<length*.7;x++)for(let j=0;j<3;j++)c.px(x0-x,y0+2+x*(slope+.35)+at(x,phase+1.2)+j,j===0?'t':'c');
 for(let x=0;x<length;x++){const w=x<length*.7?4:3;for(let j=0;j<w;j++)c.px(x0-x,y0+x*slope+at(x,phase)+j,j===0?'C':j===w-1?'c':'t');}
}
// The arc a blade just travelled. `reach` is the attack's real reach from the body's center.
function slash(c,{reach,from,to,thick,fading,px=43,py=34,R=reach-(px-CX)}){
 const step=Math.sign(to-from)*.4,n=Math.abs((to-from)/step);
 for(let i=0;i<=n;i++){const f=i/n,a=(from+i*step)*Math.PI/180,w=(fading?.5:1)*thick*Math.pow(f,.7);
  for(let r=R-w;r<=R;r+=.4){const X=Math.round(px+r*Math.cos(a)),Y=Math.round(py+r*Math.sin(a));if(fading&&((X+Y)&1))continue;c.px(X,Y,r>R-1.5?'w':r>R-w*.45?'T':'C');}}
}
// The air a thrust just split, above and below the shaft. (x, y) is the tip.
function streak(c,{x,y,deg=0,length,thick,fading}){
 const a=deg*Math.PI/180,cs=Math.cos(a),sn=Math.sin(a);
 for(let i=0;i<=length;i+=.4){const f=i/length,half=thick/2*Math.pow(Math.sin(Math.PI*Math.min(1,f*.9+.02)),.8);
  for(let j=-half;j<=half;j+=.4){if(Math.abs(j)<(f<.35?3.4:1.8))continue;
   const X=Math.round(x-i*cs-j*sn),Y=Math.round(y-i*sn+j*cs);if((fading&&((X+Y)&1))||f>.55&&((deg===90?X:Y)&1))continue;
   c.px(X,Y,half-Math.abs(j)<1.2&&f<.5?'w':Math.abs(j)>half*.6?'T':'C');}}
}
// A lying body breaking into rising spirit light. At 1 only the light is left
function dissolve(c,fade){if(!fade)return c;
 for(let j=0;j<FH;j++)for(let i=0;i<FW;i++)if(c.a[j][i]){const r=noise(i>>1,j>>1);if(r<fade)c.a[j][i]=null;else if(r<fade+.2)c.a[j][i]='T';}
 for(let i=0;i<34;i++){const X=2+noise(i,1)*66,Y=58-noise(i,2)*(12+fade*34);c.px(X,Y,i%3?'T':'w');if(i%2)c.px(X,Y+1,'C');}
 return c;}
// Everything is relative to the standing pose. x: lean at the chest, y: crouch.
function draw({x=0,y=0,headX=0,headY=0,near=[45,62],far=[27,62],hand=[52,42],blade=-28,flip=1,farHand=[29,46],farBlade=155,sway=0,tail={},arc=null,below=false,grip=22}){
 const c=new PixelCanvas(FW,FH,FW/2-CX,TOP,below?Infinity:GROUND),hipX=x*.4;
  scarf(c,31+x,30+y,tail);
  const sx=31+x,sy=32+y,ex=mix(sx,farHand[0],.5)-2,ey=mix(sy,farHand[1],.5)+1;
  c.limb(sx,sy,ex,ey,4,4,DARK,false);c.limb(ex,ey,...farHand,4,3,DARK,false);c.limb(mix(ex,farHand[0],.5),mix(ey,farHand[1],.5),mix(ex,farHand[0],.8),mix(ey,farHand[1],.8),4,4,DULL,false);if(WEAPON==='daggers')dagger(c,farHand[0],farHand[1]+1,farBlade,true);c.rect(farHand[0]-2,farHand[1],4,3,'m');
  leg(c,[33+hipX,48+y],far,false);leg(c,[40+hipX,48+y],near,true);
  c.map(28,32+y,TORSO,j=>x*(1-.6*j/8));c.map(28,40+y,KILT,j=>hipX+sway*j/9);c.map(28,29+y,COLLAR,()=>x);
  c.map(28+x+headX,13+y+headY,HEAD);
  c.rect(31+x,29+y,10,2,'C');c.rect(31+x,31+y,9,1,'t');c.rect(30+x,30+y,2,2,'c');
  if(WEAPON==='daggers')dagger(c,hand[0],hand[1],blade);else if(WEAPON==='spear')spear(c,hand[0],hand[1],blade,grip);else khopesh(c,hand[0],hand[1],blade,flip);
  const ax=43+x,ay=34+y,raised=hand[1]<ay,bx=mix(ax,hand[0],.5)+(raised?3:-1),by=mix(ay,hand[1],.5)+(raised?1:2);
  c.limb(ax,ay,bx,by,5,5,SKIN,false);c.limb(bx,by,...hand,4,4,SKIN,false);c.limb(mix(bx,hand[0],.35),mix(by,hand[1],.35),mix(bx,hand[0],.7),mix(by,hand[1],.7),5,5,GOLD,false);
  c.rect(hand[0]-2,hand[1]-2,4,4,'N');c.rect(hand[0]-2,hand[1]+1,4,1,'n');
  c.map(41+x,31+y,['.GYG.','gGGGY','gGGGG','.gGG.']);
 c.outline('K');
 if(arc)[arc].flat().forEach(a=>a.length?streak(c,a):slash(c,a));
 return c;
}
// Rows of letters turned around their middle, which lands on (x, y). `flat` squashes them against the ground.
function turned(c,x,y,rows,deg,flat=1){const a=deg*Math.PI/180,cs=Math.cos(a),sn=Math.sin(a),h=rows.length,w=Math.max(...rows.map(r=>r.length)),R=Math.ceil(Math.hypot(w,h)/2)+1;
 for(let j=-R;j<=R;j++)for(let i=-R;i<=R;i++){const v=j/flat,k=rows[Math.floor(-i*sn+v*cs+h/2)]?.[Math.floor(i*cs+v*sn+w/2)];if(k&&k!=='.')c.px(Math.round(x+i),Math.round(y+j),k);}}
// On or near the ground, where leaning is not enough: the body is laid along a
// line from the hips to the neck. head: where its middle is, seen from the neck.
function drawLow({hip,neck,head=[8,-6],headTurn=0,near,far,hand,farHand,blade=0,flip=1,grip=22,flat=1,tail={},fade=0}){
 const c=new PixelCanvas(FW,FH,FW/2-CX,TOP,GROUND),dx=neck[0]-hip[0],dy=neck[1]-hip[1],deg=Math.atan2(dx,-dy)*180/Math.PI,on=f=>[hip[0]+dx*f,hip[1]+dy*f];
 const shoulder=[neck[0]-dx*.12,neck[1]-dy*.12+2],arm=([x,y],skin,band)=>{const bx=mix(shoulder[0],x,.5)-1,by=mix(shoulder[1],y,.5)-(y>shoulder[1]+6?0:1);c.limb(...shoulder,bx,by,5,4,skin,false);c.limb(bx,by,x,y-1,4,4,skin,false);c.limb(mix(bx,x,.35),mix(by,y-1,.35),mix(bx,x,.7),mix(by,y-1,.7),4,4,band,false);};
 arm(farHand,DARK,DULL);c.rect(farHand[0]-2,farHand[1]-2,4,3,'m');if(WEAPON==='daggers')dagger(c,farHand[0]+1,farHand[1]-1,4,true);
 leg(c,[hip[0]-2,hip[1]],far,false);leg(c,[hip[0]+1,hip[1]],near,true);
 turned(c,...on(.62),TORSO,deg,flat);turned(c,...on(.1),KILT,deg,flat);turned(c,...on(.93),COLLAR,deg,flat);
 scarf(c,neck[0]-3,neck[1]-6,tail);
 turned(c,neck[0]+head[0],neck[1]+head[1],HEAD,headTurn);
 if(WEAPON==='daggers')dagger(c,hand[0],hand[1]-1,blade);else if(WEAPON==='spear')spear(c,hand[0],hand[1]-1,blade,grip);else khopesh(c,hand[0],hand[1]-1,blade,flip);
 arm(hand,SKIN,GOLD);c.rect(hand[0]-2,hand[1]-3,4,4,'N');
 c.outline('K');return dissolve(c,fade);
}
const TAU=Math.PI*2,AIR={near:[46,56],far:[29,58]};
const idle=[0,1,1,0].map((b,i)=>({y:b,hand:[52,42+b],farHand:[29,46+b],headY:i===2?1:0,tail:{slope:.55,phase:i*TAU/4,length:18}}));
const footX=[9,1,-7,-13,-11,-2,7,12],footUp=[0,0,0,5,10,10,7,3];
const run=[...Array(8)].map((_,i)=>{const k=(i+4)%8,bob=[1,2,0,-1][i%4],swing=Math.round(footX[k]/3);
 return {x:6,y:bob,headX:1,near:[40+footX[i],62-footUp[i]],far:[35+footX[k],62-footUp[k]],hand:[53+swing,42+bob],blade:-8-swing,farHand:[33+Math.round(footX[i]/1.6),43+bob],sway:-4,tail:{slope:.12,phase:i*TAU/8,length:26}};});
const air=[
 {x:3,y:-1,near:[46,55],far:[30,61],hand:[53,36],blade:-40,farHand:[24,42],sway:-1,tail:{slope:.95,length:18}},
 {x:2,near:[46,54],far:[31,57],hand:[54,36],blade:-32,farHand:[22,38],tail:{slope:.3,phase:2}},
 {x:1,near:[43,60],far:[31,56],hand:[54,30],blade:-48,farHand:[21,31],sway:1,tail:{slope:-.75,phase:3,length:20}}];
const dodge=[
 {x:9,y:7,headX:2,near:[50,62],far:[20,62],hand:[49,50],blade:165,flip:-1,farHand:[34,50],sway:-4,tail:{slope:.05,length:27,wave:1}},
 {x:14,y:10,headX:3,headY:1,near:[54,62],far:[14,62],hand:[50,53],blade:172,flip:-1,farHand:[36,55],sway:-7,tail:{slope:-.1,phase:1,length:34,wave:1}},
 {x:14,y:10,headX:3,headY:1,near:[55,62],far:[15,62],hand:[50,53],blade:172,flip:-1,farHand:[36,55],sway:-7,tail:{slope:-.1,phase:3,length:34,wave:1}},
 {x:7,y:5,headX:1,near:[50,62],far:[23,62],hand:[51,46],blade:20,farHand:[30,48],sway:-3,tail:{slope:.1,phase:4,length:27}}];
const back={slope:.15,length:24};
const light1=[
 {x:-1,hand:[48,23],blade:-105,near:[46,62],farHand:[33,42],tail:{slope:.5}},
 {x:5,y:2,hand:[55,38],blade:6,near:[50,62],far:[25,62],farHand:[22,42],sway:-2,tail:back,arc:{reach:43,from:-25,to:30,thick:13}},
 {x:6,y:3,hand:[54,43],blade:20,near:[50,62],far:[25,62],farHand:[22,42],sway:-3,tail:{...back,phase:1},arc:{reach:43,from:-25,to:34,thick:13,fading:true}},
 {x:5,y:3,hand:[53,45],blade:26,near:[50,62],far:[25,62],farHand:[24,44],sway:-1,tail:{slope:.3,phase:2}},
 {x:2,y:1,hand:[52,44],blade:4,near:[47,62],far:[26,62],farHand:[27,45],tail:{slope:.45,phase:3}}];
const light2=[
 {x:3,y:3,hand:[47,47],blade:38,flip:-1,near:[49,62],far:[25,62],farHand:[28,44],tail:{slope:.4}},
 {x:5,y:1,hand:[55,35],blade:-4,flip:-1,near:[51,62],far:[25,62],farHand:[22,45],sway:-2,tail:back,arc:{reach:43,from:34,to:-12,thick:13}},
 {x:4,y:0,hand:[54,28],blade:-32,flip:-1,near:[51,62],far:[25,62],farHand:[22,46],sway:-2,tail:{...back,phase:1},arc:{reach:43,from:34,to:-16,thick:13,fading:true}},
 {x:3,y:0,hand:[53,26],blade:-50,flip:-1,near:[50,62],far:[25,62],farHand:[24,46],tail:{slope:.35,phase:2}},
 {x:1,y:0,hand:[52,34],blade:-45,near:[47,62],far:[26,62],farHand:[27,46],tail:{slope:.5,phase:3}}];
const light3=[
 {x:-2,y:1,hand:[49,21],blade:-115,near:[46,62],farHand:[36,42],tail:{slope:.5}},
 {x:-4,y:3,headX:-1,hand:[45,17],blade:-140,near:[46,62],far:[24,62],farHand:[38,40],tail:{slope:.6,phase:1}},
 {x:8,y:5,headX:1,hand:[60,38],blade:4,near:[55,62],far:[21,62],farHand:[19,42],sway:-4,tail:{slope:.02,length:28},arc:{reach:51,from:-20,to:32,thick:18}},
 {x:9,y:6,headX:1,hand:[59,44],blade:14,near:[55,62],far:[21,62],farHand:[19,42],sway:-5,tail:{slope:.05,length:28,phase:1},arc:{reach:51,from:-20,to:34,thick:18,fading:true}},
 {x:9,y:7,headX:1,headY:1,hand:[58,49],blade:16,near:[55,62],far:[21,62],farHand:[21,46],sway:-3,tail:{slope:.25,phase:2}},
 {x:7,y:5,headX:1,hand:[57,48],blade:12,near:[53,62],far:[23,62],farHand:[24,47],sway:-1,tail:{slope:.4,phase:3}},
 {x:3,y:2,hand:[54,44],blade:-8,near:[48,62],far:[26,62],farHand:[27,46],tail:{slope:.5,phase:4}}];
const heavy=[
 {x:-2,y:2,hand:[49,24],blade:-95,near:[46,62],far:[25,62],farHand:[40,36],tail:{slope:.5}},
 {x:-4,y:4,headX:-1,hand:[46,16],blade:-125,near:[47,62],far:[23,62],farHand:[42,28],tail:{slope:.65,phase:1}},
 {x:-5,y:5,headX:-1,hand:[43,14],blade:-145,near:[47,62],far:[22,62],farHand:[40,26],tail:{slope:.7,phase:2}},
 {x:9,y:7,headX:2,hand:[61,38],blade:6,near:[56,62],far:[19,62],farHand:[50,44],sway:-5,tail:{slope:-.15,length:30},arc:{reach:55,from:-22,to:32,thick:24}},
 {x:10,y:9,headX:2,headY:1,hand:[60,47],blade:14,near:[56,62],far:[19,62],farHand:[49,52],sway:-6,tail:{slope:-.1,length:30,phase:1},arc:{reach:55,from:-22,to:34,thick:24,fading:true}},
 {x:10,y:10,headX:2,headY:2,hand:[60,52],blade:12,near:[56,62],far:[19,62],farHand:[49,56],sway:-4,tail:{slope:.15,phase:2}},
 {x:9,y:9,headX:1,headY:2,hand:[59,51],blade:12,near:[55,62],far:[21,62],farHand:[46,56],sway:-2,tail:{slope:.35,phase:3}},
 {x:4,y:4,headX:1,hand:[55,46],blade:-4,near:[49,62],far:[25,62],farHand:[30,48],tail:{slope:.5,phase:4}}];
const hurt=[
 {x:-7,y:2,headX:-3,hand:[50,30],blade:-10,near:[47,62],far:[22,62],farHand:[17,36],sway:4,tail:{slope:.2,length:14}},
 {x:-5,y:4,headX:-1,headY:2,hand:[49,40],blade:15,near:[46,62],far:[23,62],farHand:[20,45],sway:2,tail:{slope:.6,length:16,phase:2}}];
const PRONE={low:true,hip:[22,57],neck:[43,56],head:[8,-3],headTurn:22,near:[-1,62],far:[3,61],hand:[62,62],farHand:[52,61],blade:0,flip:-1,flat:.8,tail:{slope:.12,length:20,wave:1}};
const death=[
 {x:-7,y:3,headX:-3,hand:[50,32],blade:0,near:[47,62],far:[22,62],farHand:[17,38],sway:4,tail:{slope:.3,length:14}},
 {x:1,y:9,headX:1,headY:2,hand:[53,49],blade:16,near:[47,62],far:[21,62],farHand:[26,56],tail:{slope:.8,length:18}},
 {x:4,y:11,headX:3,headY:4,hand:[54,54],blade:14,near:[47,62],far:[21,62],farHand:[30,59],tail:{slope:.9,length:18,phase:1}},
 {low:true,hip:[28,53],neck:[42,42],head:[9,-4],headTurn:30,near:[17,62],far:[13,62],hand:[59,55],farHand:[50,57],blade:12,tail:{slope:-.35,length:20,phase:1}},
 PRONE,{...PRONE,fade:.18},{...PRONE,fade:.62},{...PRONE,fade:1}];
const rise=[
 {...PRONE,neck:[43,53],head:[9,-6],headTurn:8,hand:[57,62],farHand:[48,62],tail:{slope:.25,length:20,wave:1,phase:1}},
 {low:true,hip:[23,55],neck:[41,46],head:[9,-6],headTurn:12,near:[8,62],far:[4,62],hand:[53,62],farHand:[46,62],blade:0,flip:-1,flat:.9,tail:{slope:.4,length:19,phase:2}},
 {low:true,hip:[27,52],neck:[42,41],head:[8,-7],headTurn:10,near:[15,62],far:[10,62],hand:[53,62],farHand:[47,61],blade:0,flip:-1,tail:{slope:.6,length:18,phase:3}},
 {x:7,y:12,headX:3,headY:3,hand:[55,60],blade:0,flip:-1,near:[48,62],far:[18,62],farHand:[44,55],tail:{slope:.8,length:18,phase:1}},
 {x:4,y:9,headX:2,headY:2,hand:[54,54],blade:12,near:[47,62],far:[21,62],farHand:[42,52],tail:{slope:.75,length:18,phase:2}},
 {x:3,y:5,headX:1,headY:1,hand:[53,48],blade:6,near:[46,62],far:[24,62],farHand:[33,50],tail:{slope:.65,length:18,phase:3}},
 {x:1,y:2,hand:[52,44],blade:-14,near:[45,62],far:[26,62],farHand:[30,47],tail:{slope:.6,length:18}}];
const airborne=frames=>frames.map(f=>({...f,...AIR,y:Math.min(f.y||0,2)}));
const airDash=[
 {x:9,y:2,headX:2,near:[42,57],far:[24,56],hand:[49,44],blade:165,flip:-1,farHand:[36,46],sway:-5,tail:{slope:-.02,length:28,wave:1}},
 {x:13,y:4,headX:3,headY:1,near:[33,58],far:[19,55],hand:[49,46],blade:172,flip:-1,farHand:[40,48],sway:-9,tail:{slope:-.12,phase:1,length:36,wave:1}},
 {x:10,y:2,headX:2,near:[37,58],far:[24,57],hand:[50,42],blade:160,flip:-1,farHand:[34,46],sway:-6,tail:{slope:-.05,phase:3,length:32,wave:1}}];
const under={near:[49,54],far:[25,55],below:true};
const sweep={px:38,py:48,R:36,from:48,to:132,thick:14};
const downLight=[
 {x:2,y:-1,hand:[54,32],blade:-30,farHand:[22,38],tail:{slope:-.3,length:20}},
 {x:5,y:2,headX:1,headY:2,hand:[46,56],blade:84,farHand:[20,36],sway:1,tail:{slope:-.6,phase:1,length:22},arc:sweep},
 {x:4,y:2,headX:1,headY:2,hand:[39,58],blade:112,farHand:[20,36],sway:2,tail:{slope:-.6,phase:2,length:22},arc:{...sweep,to:138,fading:true}},
 {x:3,y:1,headY:1,hand:[38,57],blade:125,farHand:[21,38],sway:2,tail:{slope:-.5,phase:3}},
 {x:2,hand:[48,50],blade:60,farHand:[22,40],tail:{slope:-.4,phase:4}}].map(f=>({...f,...under}));
const KHOPESH=[light1,light2,light3,heavy,downLight];
// Daggers: near hand, off hand, both hands crossing, a two-handed lunge, and a downward stab
const cut={reach:32,thick:10};
const stab1=[
 {x:2,y:2,hand:[47,32],blade:-70,near:[47,62],far:[26,62],farHand:[35,44],farBlade:-25,tail:{slope:.45}},
 {x:7,y:3,headX:1,hand:[58,37],blade:2,near:[52,62],far:[24,62],farHand:[31,42],farBlade:-35,sway:-2,tail:back,arc:{...cut,from:-34,to:26}},
 {x:8,y:3,headX:1,hand:[57,42],blade:24,near:[52,62],far:[24,62],farHand:[32,41],farBlade:-40,sway:-3,tail:{...back,phase:1},arc:{...cut,from:-34,to:30,fading:true}},
 {x:6,y:3,headX:1,hand:[53,44],blade:20,near:[51,62],far:[25,62],farHand:[34,41],farBlade:-40,sway:-1,tail:{slope:.3,phase:2}},
 {x:4,y:2,hand:[50,42],blade:-10,near:[48,62],far:[26,62],farHand:[33,43],farBlade:-25,tail:{slope:.4,phase:3}}];
const stab2=[
 {x:5,y:3,headX:1,hand:[49,44],blade:-15,near:[50,62],far:[25,62],farHand:[40,47],farBlade:30,tail:{slope:.35}},
 {x:9,y:3,headX:1,hand:[43,42],blade:-40,near:[53,62],far:[23,62],farHand:[59,37],farBlade:-4,sway:-3,tail:back,arc:{...cut,from:30,to:-24}},
 {x:9,y:2,headX:1,hand:[42,41],blade:-45,near:[53,62],far:[23,62],farHand:[57,31],farBlade:-34,sway:-3,tail:{...back,phase:1},arc:{...cut,from:30,to:-28,fading:true}},
 {x:6,y:2,headX:1,hand:[45,42],blade:-40,near:[51,62],far:[25,62],farHand:[48,33],farBlade:-40,sway:-1,tail:{slope:.3,phase:2}},
 {x:3,y:1,hand:[49,42],blade:-30,near:[48,62],far:[26,62],farHand:[36,42],farBlade:-25,tail:{slope:.45,phase:3}}];
const cross=[
 {x:1,y:2,hand:[49,26],blade:-75,near:[47,62],farHand:[41,27],farBlade:-95,tail:{slope:.5}},
 {x:-1,y:4,hand:[46,21],blade:-110,near:[47,62],far:[24,62],farHand:[37,24],farBlade:-125,tail:{slope:.6,phase:1}},
 {x:10,y:6,headX:1,hand:[60,42],blade:18,near:[56,62],far:[21,62],farHand:[60,36],farBlade:-18,sway:-4,tail:{slope:.02,length:28},arc:[{reach:38,from:-40,to:30,thick:11},{reach:38,from:40,to:-30,thick:11}]},
 {x:11,y:7,headX:1,hand:[58,48],blade:36,near:[56,62],far:[21,62],farHand:[58,33],farBlade:-34,sway:-5,tail:{slope:.05,length:28,phase:1},arc:[{reach:38,from:-40,to:34,thick:11,fading:true},{reach:38,from:40,to:-34,thick:11,fading:true}]},
 {x:10,y:7,headX:1,headY:1,hand:[56,50],blade:30,near:[55,62],far:[21,62],farHand:[52,36],farBlade:-25,sway:-3,tail:{slope:.25,phase:2}},
 {x:7,y:5,headX:1,hand:[54,48],blade:14,near:[53,62],far:[23,62],farHand:[42,42],farBlade:-20,sway:-1,tail:{slope:.4,phase:3}},
 {x:3,y:2,hand:[52,44],blade:-10,near:[48,62],far:[26,62],farHand:[32,45],tail:{slope:.5,phase:4}}];
const lunge=[
 {x:3,y:7,hand:[42,44],blade:-8,near:[50,62],far:[24,62],farHand:[34,45],farBlade:-8,tail:{slope:.3}},
 {x:8,y:9,headX:1,hand:[41,46],blade:-4,near:[54,62],far:[20,62],farHand:[35,47],farBlade:-4,sway:-3,tail:{slope:.05,length:28,phase:1}},
 {x:11,y:9,headX:2,hand:[46,45],blade:0,near:[57,62],far:[17,62],farHand:[42,46],farBlade:0,sway:-5,tail:{slope:-.05,length:32,phase:2}},
 {x:15,y:9,headX:2,hand:[64,42],blade:0,near:[60,62],far:[15,62],farHand:[64,37],farBlade:0,sway:-6,tail:{slope:-.08,length:34,wave:1},arc:{reach:43,from:-15,to:15,thick:22,py:40}},
 {x:15,y:10,headX:2,hand:[64,43],blade:2,near:[60,62],far:[15,62],farHand:[63,38],farBlade:-2,sway:-6,tail:{slope:-.05,length:34,phase:1},arc:{reach:43,from:-15,to:18,thick:22,py:40,fading:true}},
 {x:14,y:10,headX:2,headY:1,hand:[61,46],blade:8,near:[59,62],far:[17,62],farHand:[57,42],farBlade:4,sway:-4,tail:{slope:.15,phase:2}},
 {x:10,y:8,headX:1,headY:1,hand:[57,47],blade:6,near:[55,62],far:[21,62],farHand:[46,45],farBlade:0,sway:-2,tail:{slope:.35,phase:3}},
 {x:4,y:4,headX:1,hand:[53,45],blade:-8,near:[49,62],far:[25,62],farHand:[33,47],tail:{slope:.5,phase:4}}];
const point={px:38,py:48,R:33,from:60,to:122,thick:15};
const downStab=[
 {x:2,y:-2,hand:[51,34],blade:60,farHand:[33,32],farBlade:70,tail:{slope:-.3,length:20}},
 {x:4,y:3,headX:1,headY:2,hand:[46,58],blade:86,farHand:[36,57],farBlade:94,sway:1,tail:{slope:-.6,phase:1,length:22},arc:point},
 {x:4,y:3,headX:1,headY:2,hand:[45,59],blade:90,farHand:[36,58],farBlade:92,sway:2,tail:{slope:-.6,phase:2,length:22},arc:{...point,fading:true}},
 {x:3,y:1,headY:1,hand:[46,54],blade:80,farHand:[34,52],farBlade:96,sway:2,tail:{slope:-.5,phase:3}},
 {x:2,hand:[49,48],blade:40,farHand:[30,46],farBlade:60,tail:{slope:-.4,phase:4}}].map(f=>({...f,...under}));
const DAGGERS=[stab1,stab2,cross,lunge,downStab];
// Spear: both hands on the shaft. The near hand drives it, the far hand guides it.
const hold=(f,ahead=11)=>{const a=f.blade*Math.PI/180;return {...f,farHand:[f.hand[0]+Math.round(ahead*Math.cos(a)),f.hand[1]+Math.round(ahead*Math.sin(a))]};};
// A thrust whose tip ends exactly `reach` from the body's center.
const thrust=(f,reach,{ahead=9,...air})=>{const a=f.blade*Math.PI/180,tip=(CX+reach-f.hand[0])/Math.cos(a);
 return hold({...f,grip:LENGTH-tip,arc:{x:CX+reach,y:f.hand[1]+tip*Math.sin(a),deg:f.blade,...air}},ahead);};
const jab={length:34,thick:15,ahead:-10};
const thrust1=[
 hold({x:-2,y:3,hand:[41,42],blade:3,grip:27,near:[48,62],far:[22,62],tail:{slope:.45}}),
 thrust({x:7,y:3,headX:1,hand:[61,41],blade:5,near:[53,62],far:[22,62],sway:-3,tail:back},58,jab),
 thrust({x:7,y:4,headX:1,hand:[60,42],blade:4,near:[53,62],far:[22,62],sway:-3,tail:{...back,phase:1}},58,{...jab,fading:true}),
 hold({x:4,y:3,hand:[53,43],blade:3,grip:24,near:[51,62],far:[23,62],sway:-1,tail:{slope:.3,phase:2}},-9),
 hold({x:1,y:2,hand:[46,43],blade:-2,grip:25,near:[49,62],far:[24,62],tail:{slope:.4,phase:3}},10)];
const thrust2=[
 hold({x:0,y:1,hand:[42,36],blade:9,grip:27,near:[49,62],far:[23,62],tail:{slope:.4}}),
 thrust({x:8,y:2,headX:1,hand:[61,37],blade:12,near:[55,62],far:[22,62],sway:-3,tail:back},58,jab),
 thrust({x:8,y:3,headX:1,hand:[60,38],blade:11,near:[55,62],far:[22,62],sway:-3,tail:{...back,phase:1}},58,{...jab,fading:true}),
 hold({x:5,y:3,hand:[53,41],blade:7,grip:24,near:[52,62],far:[23,62],sway:-1,tail:{slope:.3,phase:2}},-9),
 hold({x:2,y:2,hand:[46,42],blade:0,grip:25,near:[49,62],far:[24,62],tail:{slope:.4,phase:3}},10)];
const drive={length:40,thick:19,ahead:-11};
const thrust3=[
 hold({x:-1,y:3,hand:[41,41],blade:2,grip:28,near:[48,62],far:[23,62],tail:{slope:.5}}),
 hold({x:-5,y:5,headX:-1,hand:[35,42],blade:3,grip:28,near:[48,62],far:[20,62],tail:{slope:.6,phase:1}}),
 thrust({x:11,y:6,headX:1,hand:[65,43],blade:2,near:[58,62],far:[18,62],sway:-5,tail:{slope:.02,length:28}},61,drive),
 thrust({x:12,y:7,headX:1,hand:[65,44],blade:1,near:[58,62],far:[18,62],sway:-5,tail:{slope:.05,length:28,phase:1}},61,{...drive,fading:true}),
 hold({x:11,y:7,headX:1,headY:1,hand:[61,46],blade:4,grip:22,near:[57,62],far:[19,62],sway:-3,tail:{slope:.25,phase:2}},-10),
 hold({x:7,y:5,headX:1,hand:[54,46],blade:2,grip:23,near:[54,62],far:[21,62],sway:-1,tail:{slope:.4,phase:3}},-9),
 hold({x:3,y:3,hand:[47,44],blade:-3,grip:25,near:[50,62],far:[24,62],tail:{slope:.5,phase:4}},10)];
const lance={length:54,thick:19,ahead:-12};
const pierce=[
 hold({x:-3,y:4,hand:[40,41],blade:0,grip:28,near:[49,62],far:[22,62],tail:{slope:.5}}),
 hold({x:-7,y:7,headX:-1,hand:[33,43],blade:1,grip:28,near:[49,62],far:[18,62],tail:{slope:.65,phase:1}}),
 hold({x:-8,y:8,headX:-1,hand:[31,44],blade:1,grip:28,near:[49,62],far:[17,62],tail:{slope:.7,phase:2}}),
 thrust({x:15,y:9,headX:2,hand:[69,44],blade:0,near:[61,62],far:[14,62],sway:-6,tail:{slope:-.12,length:34,wave:1}},62,lance),
 thrust({x:15,y:10,headX:2,hand:[69,45],blade:0,near:[61,62],far:[14,62],sway:-6,tail:{slope:-.08,length:34,phase:1,wave:1}},62,{...lance,fading:true}),
 hold({x:14,y:10,headX:2,headY:1,hand:[65,47],blade:3,grip:21,near:[60,62],far:[16,62],sway:-4,tail:{slope:.15,phase:2}},-11),
 hold({x:10,y:8,headX:1,headY:1,hand:[57,47],blade:3,grip:22,near:[56,62],far:[20,62],sway:-2,tail:{slope:.35,phase:3}},-10),
 hold({x:4,y:4,headX:1,hand:[48,45],blade:-3,grip:25,near:[51,62],far:[24,62],tail:{slope:.5,phase:4}},10)];
const plunge=(f,fading)=>({...f,grip:LENGTH-(85-f.hand[1]),farHand:[f.hand[0]-2,f.hand[1]-9],arc:{x:f.hand[0],y:85,deg:90,length:34,thick:17,fading}});
const downThrust=[
 {x:2,y:-2,hand:[44,32],blade:80,grip:24,farHand:[38,24],tail:{slope:-.3,length:20}},
 plunge({x:3,y:3,headX:1,headY:2,hand:[44,53],blade:90,sway:1,tail:{slope:-.6,phase:1,length:22}},false),
 plunge({x:3,y:3,headX:1,headY:2,hand:[44,54],blade:90,sway:2,tail:{slope:-.6,phase:2,length:22}},true),
 {x:3,y:1,headY:1,hand:[45,48],blade:82,grip:24,farHand:[42,38],sway:2,tail:{slope:-.5,phase:3}},
 {x:2,hand:[49,43],blade:55,grip:23,farHand:[42,34],tail:{slope:-.4,phase:4}}].map(f=>({...f,...under}));
const SPEAR=[thrust1,thrust2,thrust3,pierce,downThrust];
if(WEAPON==='spear'){
 // Too long to hold like a sword: upright at rest, low at a run, level when falling
 const change=(frames,changes)=>frames.forEach((f,i)=>Object.assign(f,changes[i]));
 idle.forEach(f=>Object.assign(f,{blade:-84,grip:19}));
 run.forEach(f=>Object.assign(f,{blade:6,grip:26}));
 change(air,[{blade:-24,grip:24},{blade:-14,grip:24},{blade:-30,grip:24}]);
 change(hurt,[{blade:-35},{blade:-20}]);
 change(death,[{blade:-20},{blade:8},{blade:4},{blade:6}]);
 change(rise,[{},{},{},{blade:2},{blade:-14},{blade:-45},{blade:-72,grip:19}]);
}
const [first,second,third,strong,down]={khopesh:KHOPESH,daggers:DAGGERS,spear:SPEAR}[WEAPON];
const ROWS=[idle,run,air,dodge,first,second,third,strong,...[first,second,third,strong].map(airborne),hurt,death,airDash,down,rise];
const sheet=new PixelCanvas(FW*COLS,FH*ROWS.length);
ROWS.forEach((frames,r)=>frames.forEach((p,i)=>sheet.stamp((p.low?drawLow:draw)(p),i*FW,r*FH)));
sheet.save(process.argv[3]);
if(process.argv[4])sheet.save(process.argv[4],{scale:2,background:'2a2420'});
console.log('rows',ROWS.length,'frames',ROWS.map(r=>r.length).join(','),'total',ROWS.flat().length);
