// Draws the tomb guardian: the sarcophagus, the mummy-king inside it, and the
// shockwave its slams send along the floor. 224x120 frames, one animation per row.
// Usage: node tomb_guardian.js <game folder> [preview folder]
const {PixelCanvas}=require('./pixel_canvas.js');
const GAME=process.argv[2],PREVIEW=process.argv[3],DIR=GAME+'/enemies/tomb_guardian/';
require('fs').mkdirSync(DIR,{recursive:true});
const FW=224,FH=120,GROUND=116,CX=112; // the body stands on (CX, GROUND), facing right
const LW=40,LH=100; // the lid, before any squash or swing

// --- The lid's painted face, drawn once and sampled for every pose ---
function halfWidth(y){const v=y/LH;
 if(v<.12)return LW/2*(.56+.34*Math.sqrt(v/.12));
 if(v<.3)return LW/2*(.9+.1*(v-.12)/.18);
 if(v<.94)return LW/2*(1-.26*(v-.3)/.64);
 return LW/2*(.74-1.2*(v-.94));}
const inside=(x,y)=>y>=0&&y<LH&&Math.abs(x+.5-LW/2)<=halfWidth(y);
function paintLid(eyes){const c=new PixelCanvas(LW,LH),m=LW/2;
 for(let y=0;y<LH;y++)for(let x=0;x<LW;x++){if(!inside(x,y))continue;const d=x+.5-m,ad=Math.abs(d);let k;
  if(y<30&&(ad>7||y<7))k=(y>>1)%2?'B':'G';                  // striped headcloth
  else if(y<28)k=ad>5.5?'G':'Y';                             // gold face
  else if(y<38)k=['G','B','t','G','C','B','G','t','G','g'][y-28]; // broad collar
  else if(y<48)k=(y===40||y===45)?'g':'Y';                   // crossed arms
  else if(y<94){k=ad<4?'B':'G';if(y>=52&&y<62&&ad>=4)k=((ad+y)>>1)%3===0?'t':(y%3?'B':'G');}  // lapis band, spread wings
  else k=y===95?'g':'G';
  if(ad>m-1.5&&k!=='B')k=d<0?'Y':'g';                        // lit left edge, shaded right
  c.px(x,y,k);}
 for(let y=64;y<92;y+=4)c.rect(m-2+((y*7)%3)-1,y,2+(y%8?1:0),2,'Y'); // glyphs on the band
 c.rect(m-1,2,2,5,'Y');c.px(m-1,3,'B');                    // the cobra on the brow
 c.rect(m-6,12,4,1,'B');c.rect(m+2,12,4,1,'B');            // brows
 const eye=eyes==='closed'?['KKKK']:['KKKK',eyes==='angry'?'KPPK':'KTTK','.KK.'];
 c.map(m-6,14,eye);c.map(m+2,14,eye);
 c.rect(m-1,17,2,4,'G');c.rect(m-2,23,4,1,'g');            // nose, mouth
 for(let y=28;y<35;y++)c.rect(m-2,y,4,1,y%2?'B':'Y');      // beard
 c.rect(m-12,39,24,2,'G');c.rect(m-12,44,24,2,'G');        // forearms
 for(let i=0;i<14;i++){c.px(m-8+i*.5,34+i,i%3?'Y':'B');c.px(m-7+i*.5,34+i,i%3?'B':'Y');} // crook
 c.px(m-9,33,'Y');c.px(m-10,34,'Y');c.px(m-10,35,'B');
 for(let i=0;i<14;i++)c.px(m+7-i*.4,34+i,i%2?'B':'Y');      // flail
 [[m+8,33],[m+10,34],[m+11,36]].forEach(([x,y])=>c.rect(x,y,1,3,'B'));
 return c;}
function paintLidBack(){const c=new PixelCanvas(LW,LH);for(let y=0;y<LH;y++)for(let x=0;x<LW;x++)if(inside(x,y))c.px(x,y,(x%8===0)?'z':(y%23===0?'g':'Z'));return c;}
const LIDS={open:paintLid('open'),closed:paintLid('closed'),angry:paintLid('angry')},BACK=paintLidBack();
const sample=(lid,x,y)=>{x=Math.floor(x);y=Math.floor(y);return x>=0&&y>=0&&x<LW&&y<LH?lid.a[y][x]:null;};

// pose: squash (height scale), lift (feet off the floor), lid angle (0 shut, 180 swung forward), eyes, effects
function coffin({squash=1,lift=0,angle=0,eyes='open',glow=0,dust=0,smear=0,scarabs=0,cracks=0,burst=0,mummy=true,bob=0}){
 const c=new PixelCanvas(FW,FH),sy=squash,sx=1/Math.sqrt(squash),w=LW*sx,h=LH*sy;
 const left=CX-w/2,top=GROUND-lift-h+bob,bottom=GROUND-lift;
 const at=(x,y)=>[(x-left)/sx,(y-top)/sy];
 // The box behind the lid, its side showing as depth
 for(let y=Math.floor(top);y<bottom;y++)for(let x=Math.floor(left)-1;x<left+w+4;x++){const [u,v]=at(x-3,y);if(inside(Math.floor(u),Math.floor(v)))c.px(x,y,x>left+w?'z':'g');}
 const open=angle>0||burst>=2;
 if(open)for(let y=Math.floor(top);y<bottom;y++)for(let x=Math.floor(left);x<left+w;x++){const [u,v]=at(x,y);if(!inside(Math.floor(u),Math.floor(v)))continue;
  let k=inside(Math.floor(u)-2,Math.floor(v))&&inside(Math.floor(u)+2,Math.floor(v))&&inside(Math.floor(u),Math.floor(v)-2)&&inside(Math.floor(u),Math.floor(v)+2)?'f':'g';
  if(mummy&&k==='f'&&Math.abs(u-LW/2)<8-Math.max(0,8-v)*.6&&v>4&&v<97)k=v<26?'a':'e';
  if(mummy&&Math.abs(v-15)<1.5&&(Math.abs(u-LW/2+4)<1.5||Math.abs(u-LW/2-4)<1.5))k=glow>0||burst?'P':'T';
  c.px(x,y,k);}
 // The lid, hinged on its front edge and swung toward us
 const hinge=left+w,face=angle<=90?LIDS[eyes]:BACK,q=angle*Math.PI/180,reach=-w*Math.cos(q);
 if(burst<2){if(angle===0)for(let y=Math.floor(top);y<bottom;y++)for(let x=Math.floor(left);x<left+w;x++){const [u,v]=at(x,y),k=sample(face,u,v);if(k)c.px(x,y,k);}
 else{const x0=Math.min(hinge,hinge+reach),x1=Math.max(hinge,hinge+reach);
  for(let x=Math.floor(x0);x<=x1;x++){const t=Math.abs(reach)<1?0:(x-hinge)/reach;if(t<0||t>1)continue;const s=1+.22*Math.sin(q)*t,u=(1-t)*LW,mid=(top+bottom)/2;
   for(let y=Math.floor(mid-h*s/2);y<mid+h*s/2;y++){const k=sample(face,Math.min(LW-1,u),(y-(mid-h*s/2))/s/sy);if(k)c.px(x,y,k);}}}}
 // Cracks spreading from the face, red light behind them
 if(cracks)for(let n=0;n<cracks*5;n++){let x=CX+((n*13)%17)-8,y=top+20+((n*29)%60);for(let i=0;i<10;i++){x+=((n+i)%3)-1;y+=1+(i%2);c.px(x,y,cracks>1&&i%3===0?'P':'K');}}
 // Shattered lid pieces flying off and lying on the floor
 if(burst>=2){const fly=burst===2?1:0;for(let n=0;n<9;n++){const px=CX+(n-4)*(burst===2?14:12)+(n%2?6:-4),py=burst===2?top+10+n*9-(n%3)*6:GROUND-3-(n%2)*2,lid=LIDS.open;
  for(let j=0;j<6+(n%3)*2;j++)for(let i=0;i<7+(n%2)*3;i++){const k=sample(lid,(n*4+i)%LW,(n*11+j)%LH);if(k&&(i+j*fly)%9!==8)c.px(px+i,py+j-(fly?0:4),k);}}}
 c.outline('K');
 // Danger glow along the base, scarabs spilling out, dust, the slash of the lid
 if(glow)for(let i=-24;i<=24;i++){const hgt=Math.round(glow*4*(1-Math.abs(i)/26))+((i*7)%3===0?1:0);for(let j=0;j<hgt;j++)c.px(CX+i,GROUND-j,j<hgt/2?'P':'R');}
 for(let n=0;n<scarabs;n++){const x=CX+14+n*9,y=GROUND-2;c.map(x,y-2,['.GBG','GBBBK','.K.K.']);}
 if(dust)for(let i=0;i<46*dust;i++){const s=i%2?1:-1,d=w/2+2+((i*7)%(26*dust))|0,hgt=Math.max(1,7-d/6)*dust;c.px(CX+s*d,GROUND-((i*5)%Math.ceil(hgt+1)),['W','L','1','2'][i%4]);}
 // The lid's sweep: a crescent in front, like the other enemies' slashes
 if(smear){const mid=(top+bottom)/2;for(let a=-80;a<=80;a+=.4){const f=1-Math.abs(a)/80,thick=(smear===1?16:8)*Math.pow(f,.6);for(let r=58-thick;r<=58;r+=.5){const q=a*Math.PI/180,X=hinge+4+r*Math.cos(q),Y=mid+r*.85*Math.sin(q);if(smear===2&&((Math.round(X)+Math.round(Y))&1))continue;c.px(X,Y,r>56?'w':r>50?'H':'G');}}}
 return c;}

// --- The mummy-king, seen from the side ---
const LINEN=['W','L','l'],SHADE=['L','l','l'];
function limb(c,a,b,w0,w1,pal){c.limb(a[0],a[1],b[0],b[1],w0,w1,pal);}
function mummyKing({x=0,y=0,headX=0,headY=0,near=[118,116],far=[104,116],hand=[128,86],farHand=[100,88],eyes='T',smear=0,dust=0,mound=0,stars=0,glow=0}){
 const c=new PixelCanvas(FW,FH,0,0,GROUND),hip=[CX-2+x*.4,84+y],sh=[CX+x,62+y];
 if(mound<1){
  const fe=[(sh[0]-4+farHand[0])/2-3,(sh[1]+farHand[1])/2];limb(c,[sh[0]-4,sh[1]],fe,6,6,SHADE);limb(c,fe,farHand,6,5,SHADE);c.rect(farHand[0]-2,farHand[1],5,4,'l');
  for(const [f,pal,dx] of [[far,SHADE,-3],[near,LINEN,3]]){const kn=[(hip[0]+dx+f[0])/2+4,(hip[1]+f[1])/2];limb(c,[hip[0]+dx,hip[1]],kn,9,8,pal);limb(c,kn,[f[0],f[1]-3],8,6,pal);c.rect(f[0]-3,f[1]-2,11,3,pal[0]);}
  c.limb(hip[0],hip[1],sh[0],sh[1],18,20,['W','W','L'],false);
  for(let i=1;i<6;i++){const t=i/6;c.rect(Math.round(hip[0]+(sh[0]-hip[0])*t)-8+(i%2)*3,Math.round(hip[1]+(sh[1]-hip[1])*t),13,1,'L');}
  // Belt, apron and broad collar
  c.rect(hip[0]-11,hip[1]-2,22,3,'R');c.rect(hip[0]+5,hip[1]-2,3,3,'Y');
  for(let j=0;j<16;j++){const half=4+j*.4;for(let i=-half;i<=half;i++)c.px(hip[0]+6+i,hip[1]+1+j,Math.abs(i)>half-1?'g':((i+20)>>1)%2?'B':'G');}
  for(let j=0;j<8;j++)c.rect(sh[0]-10+j*.4,sh[1]+j,22-j*.8,1,['G','B','t','G','C','B','G','g'][j]);
  // Head: striped headcloth, cobra, wrapped face with one glowing eye
  const hx=sh[0]+2+headX,hy=sh[1]-13+headY;
  for(let j=0;j<16;j++){const back=j<9?7:7-(j-9)*.15,front=j<4?4+j*.5:6;for(let i=-back;i<=front;i++)c.px(hx+i,hy+j-5,((j>>1)%2)?'B':'G');}
  for(let j=0;j<10;j++)for(let i=-8-j*.4;i<-5;i++)c.px(hx+i,hy+j+4,((j>>1)%2)?'B':'G'); // the cloth's tail behind
  for(let j=0;j<9;j++)for(let i=0;i<=7;i++)c.px(hx+i,hy+j,(i*2+j)%5===0?'L':'W');
  c.px(hx+8,hy+4,'W');c.rect(hx+4,hy+2,3,2,eyes);c.px(hx+3,hy+2,eyes==='P'?'R':'t');
  c.rect(hx+3,hy-7,2,3,'Y');c.px(hx+4,hy-8,'G');
  // Arm reaching to the near hand, trailing loose linen
  const ne=[(sh[0]+4+hand[0])/2+(hand[1]<sh[1]?4:-2),(sh[1]+hand[1])/2+(hand[1]<sh[1]?0:4)];
  limb(c,[sh[0]+4,sh[1]+2],ne,8,7,LINEN);limb(c,ne,hand,7,6,LINEN);
  c.rect(hand[0]-3,hand[1]-3,7,6,'L');[[0,0],[2,1],[4,0]].forEach(([i,j])=>c.rect(hand[0]+3+i,hand[1]-2+j*2,2,1,'S'));
  for(let i=0;i<9;i++)c.px(ne[0]-2-(i%2),ne[1]+2+i,i%3?'L':'l');
 }
 if(mound)for(let i=-24;i<=24;i++){const top=Math.round(mound*13*Math.pow(1-(i/25)**2,.8));for(let j=0;j<top;j++)c.px(CX+i,GROUND-j,j===top-1?'W':(i*3+j*5)%7===0?'l':'L');}
 if(mound>=1){c.map(CX-12,GROUND-12,['..GGBBGGBB..','.GBBGGBBGGB.','GGBBGGBBGGBB']);c.rect(CX+8,GROUND-7,4,6,'R');}
 c.outline('K');
 if(smear)for(let a=-70;a<=50;a+=.5){const f=(a+70)/120,thick=(smear===1?18:9)*Math.pow(f,.7);for(let r=50-thick;r<=50;r+=.5){const q=a*Math.PI/180,X=sh[0]+6+r*Math.cos(q),Y=sh[1]+8+r*Math.sin(q);if(smear===2&&((Math.round(X)+Math.round(Y))&1))continue;c.px(X,Y,r>48?'w':r>42?'H':'G');}}
 if(dust)for(let i=0;i<60;i++){const d=8+((i*13)%46),hgt=Math.max(1,9-d/6);c.px(CX-18-d,GROUND-((i*5)%Math.ceil(hgt+1)),['W','L','1','2'][i%4]);}
 if(glow)for(let i=-26;i<=26;i++){const hgt=Math.round(glow*4*(1-Math.abs(i)/28))+((i*7)%3===0?1:0);for(let j=0;j<hgt;j++)c.px(CX+i,GROUND-j,j<hgt/2?'P':'R');}
 for(let n=0;n<stars;n++){const a=n*2.1+stars,X=sh[0]+3+Math.cos(a)*10,Y=sh[1]-30+Math.sin(a)*3;c.map(Math.round(X),Math.round(Y),['.Y.','YHY','.Y.']);}
 return c;}

const COFFIN={
 idle:[{eyes:'closed'},{},{bob:1},{}],
 crouch:[{squash:.95,glow:1},{squash:.9,glow:2},{squash:.86,glow:3,eyes:'angry'}],
 air:[{squash:1.08,lift:6},{squash:1.03,lift:10}],
 land:[{squash:.84,dust:1},{squash:.93,dust:.6}],
 lid_windup:[{angle:8,glow:1},{angle:14,glow:2},{angle:20,glow:3,eyes:'angry'}],
 lid_strike:[{angle:110,smear:1},{angle:170,smear:2}],
 lid_recover:[{angle:170},{angle:130},{angle:70},{angle:25}],
 summon:[{angle:10,scarabs:1},{angle:14,scarabs:2},{angle:16,scarabs:3}],
 break:[{cracks:1,eyes:'angry'},{cracks:2,eyes:'angry',glow:2},{burst:2,glow:3},{burst:3}],
 empty:[{burst:3,mummy:false}]};
const step=[8,4,0,-4,-8,-3],rise=[0,0,0,0,3,4];
const MUMMY={
 idle:[{},{y:1},{y:1,headY:1},{}],
 walk:[...Array(6)].map((_,i)=>{const k=(i+3)%6;return {y:i%3===1?-1:0,near:[118+step[i],116-rise[i]],far:[106+step[k],116-rise[k]],hand:[127,86+(i%3)],farHand:[100+step[i]/2,88]};}),
 crouch:[{y:3,glow:1},{y:6,glow:2,hand:[126,92]},{y:8,glow:3,hand:[125,94],eyes:'P'}],
 air:[{y:-4,near:[120,110],far:[102,112],hand:[132,70]},{y:-2,near:[118,112],far:[104,114],hand:[130,78]}],
 land:[{y:8,dust:1,near:[124,116],far:[98,116],hand:[136,104]},{y:4,near:[120,116],far:[102,116]}],
 swipe_windup:[{x:-3,hand:[118,58],farHand:[96,80]},{x:-5,y:2,hand:[112,50],farHand:[94,78]},{x:-6,y:3,hand:[110,46],farHand:[94,76],eyes:'P'}],
 swipe:[{x:6,y:3,headX:2,hand:[150,96],near:[128,116],far:[98,116],smear:1},{x:7,y:4,headX:2,hand:[146,104],near:[128,116],far:[98,116],smear:2}],
 swipe_recover:[{x:6,y:5,headX:2,headY:2,hand:[144,106],near:[128,116],far:[98,116]},{x:4,y:3,headX:1,headY:1,hand:[138,100],near:[124,116],far:[100,116]},{x:1,y:1,hand:[130,90]}],
 summon:[{hand:[134,70],farHand:[110,68]},{y:2,hand:[140,62],farHand:[116,60],eyes:'P'},{y:2,hand:[142,60],farHand:[118,58],eyes:'P'}],
 charge_windup:[{x:-4,y:6,hand:[104,96],farHand:[94,96],glow:2},{x:-6,y:9,hand:[100,100],farHand:[92,100],glow:3,eyes:'P'}],
 charge:[{x:14,y:6,headX:4,headY:4,near:[132,116],far:[96,112],hand:[150,80],farHand:[136,84],dust:1,eyes:'P'},{x:14,y:5,headX:4,headY:4,near:[124,112],far:[104,116],hand:[150,82],farHand:[136,86],dust:1,eyes:'P'}],
 dazed:[{x:-5,y:6,headX:-2,headY:4,hand:[118,104],farHand:[100,104],stars:3},{x:-5,y:7,headX:-3,headY:5,hand:[118,105],farHand:[100,105],stars:4}],
 death:[{x:-8,y:4,headX:-4,hand:[110,60],farHand:[92,62],eyes:'P'},{x:-4,y:14,headX:1,headY:2,eyes:'K',mound:.25},{x:0,y:26,headX:2,headY:3,eyes:'K',mound:.55},{x:1,y:38,headX:2,headY:3,eyes:'K',mound:.85},{y:80,mound:1}]};
function sheet(rows,draw,file){const cols=Math.max(...Object.values(rows).map(r=>r.length)),s=new PixelCanvas(FW*cols,FH*Object.keys(rows).length);
 Object.values(rows).forEach((frames,r)=>frames.forEach((p,i)=>s.stamp(draw(p),i*FW,r*FH)));
 s.save(DIR+file+'.png');if(PREVIEW)s.save(PREVIEW+'/'+file+'_preview.png',{scale:1,background:'2a2420'});
 console.log(file,Object.entries(rows).map(([k,v])=>k+':'+v.length).join(' '));}
sheet(COFFIN,coffin,'sarcophagus');
sheet(MUMMY,mummyKing,'mummy_king');
// --- Shockwave: a low crest of sand with a red edge, 4 frames, moving right ---
const SW=40,SH=24,wave=new PixelCanvas(SW*4,SH);
for(let f=0;f<4;f++){const c=new PixelCanvas(SW,SH);
 for(let i=0;i<SW;i++){const t=i/SW,hgt=Math.round(16*Math.pow(Math.sin(Math.PI*Math.min(1,t*1.15)),1.6)*(t>.55?1:.4+t*1.1))+((i+f*3)%4===0?1:0);
  for(let j=0;j<hgt;j++){const top=j>=hgt-2;c.px(i,SH-2-j,top?(t>.6?'P':'R'):j>hgt-5?'1':(i+j+f)%5===0?'W':'2');}}
 for(let n=0;n<5;n++)c.px(10+((n*7+f*5)%26),2+((n*5+f*3)%8),n%2?'Y':'F');
 c.outline('K');wave.stamp(c,f*SW,0);}
wave.save(DIR+'shockwave.png');if(PREVIEW)wave.save(PREVIEW+'/shockwave_preview.png',{scale:3,background:'2a2420'});
