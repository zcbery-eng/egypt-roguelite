// Draws the tomb's stone, columns, paintings, torch, doorway, platform and trap.
// Usage: node tomb.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const GAME=process.argv[2],TOMB=GAME+'/levels/tomb/art/';
require('fs').mkdirSync(TOMB,{recursive:true});
let seed=5;const rnd=n=>{seed=(Math.imul(seed,1103515245)+12345)&0x7fffffff;return (seed>>8)%n;};
const GLYPHS={
 ankh:['.###.','#...#','#...#','.###.','#####','..#..','..#..','..#..','..#..'],
 eye:['..#######..','.#..###..#.','#...###...#','.#..###..#.','..#######..','...#..##...','..#....###.'],
 water:['#...#...#.','.#.#.#.#.#','..#...#...','..........','#...#...#.','.#.#.#.#.#','..#...#...'],
 feather:['..##.','.####','.####','.####','.###.','.###.','..#..','..#..','..#..'],
 sun:['..###..','.#...#.','#..#..#','#.###.#','#..#..#','.#...#.','..###..'],
 bird:['.##......','####.....','.###.....','.#####...','.######..','..######.','...##..##','...#.....','..###....'],
 jackal:['#.#.........','###.........','####........','.##......##.','.#########.#','.########..#','.##....##..#','####..####..'],
 snake:['.##.......','####......','.##...##..','.#####.###','..##...##.']};
// Carved glyph: a dark cut with a lit lower edge
function carve(c,name,x,y,cut='5',lit='2'){const g=GLYPHS[name];for(const [d,k] of [[1,lit],[0,cut]])g.forEach((r,j)=>[...r].forEach((v,i)=>{if(v==='#')c.px(x+i+d,y+j+d,k);}));}
const NAMES=['ankh','eye','feather','jackal','water','sun','bird','snake'];
function glyphRow(c,x0,x1,y,h,first=0){let x=x0;for(let n=first;;n++){const g=NAMES[n%NAMES.length],w=GLYPHS[g][0].length;if(x+w+1>x1)break;carve(c,g,x,y+Math.floor((h-GLYPHS[g].length)/2));x+=w+4;}}
// Staggered bricks. Tiles when w is a multiple of bw and h of 2*bh.
function bricks(c,x0,y0,w,h,bw,bh,[hi,mid,lo,gap],detail=true){
 for(let r=0;r*bh<h;r++)for(let b=-1;b*bw<w;b++){const bx=b*bw+(r%2?bw/2:0),by=r*bh,chip=rnd(5),tone=rnd(6)===0?lo:mid;
  for(let j=0;j<bh&&by+j<h;j++)for(let i=0;i<bw;i++){const X=((bx+i)%w+w)%w;if(b===-1&&bx+i<0&&w%bw===0)continue;if(bx+i<0||bx+i>=w&&w%bw!==0)continue;
   let k=tone;if(i===bw-1||j===bh-1)k=gap;else if(j===0)k=hi;else if(i===bw-2||j===bh-2)k=lo;c.px(x0+X,y0+by+j,k);}
  if(detail){for(let n=0;n<2;n++)c.rect(x0+((bx+2+rnd(bw-5))%w+w)%w,y0+by+2+rnd(Math.max(1,bh-5)),1+rnd(2),1,rnd(2)?lo:hi);
   if(chip===0)for(let n=0,X=bx+3+rnd(bw-6);n<bh-3;n++){X+=rnd(3)-1;if(X>bx&&X<bx+bw-2&&by+1+n<h)c.px(x0+(X%w+w)%w,y0+by+1+n,gap);}}}
}
const save=(c,f)=>c.save(f+'.png');
// --- Heavy structure: floor, walls, ceiling ---
const DARK=['6','7','8','f'];
const floor=new PixelCanvas(128,40);bricks(floor,0,4,128,36,32,12,DARK);
floor.rect(0,0,128,1,'1');floor.rect(0,1,128,2,'3');floor.rect(0,3,128,1,'5');floor.rect(0,4,128,1,'f');
for(let x=31;x<128;x+=32)floor.rect(x,1,1,3,'5');for(let n=0;n<14;n++)floor.rect(rnd(124),1+rnd(2),1+rnd(3),1,'2');save(floor,TOMB+'floor');
const wall=new PixelCanvas(32,96);bricks(wall,0,0,32,96,16,12,DARK);wall.rect(30,0,1,96,'6');wall.rect(31,0,1,96,'f');wall.rect(29,0,1,96,'7');save(wall,TOMB+'wall');
const ceiling=new PixelCanvas(128,32);bricks(ceiling,0,0,128,28,32,14,DARK);ceiling.rect(0,28,128,1,'6');ceiling.rect(0,29,128,2,'7');ceiling.rect(0,31,128,1,'f');save(ceiling,TOMB+'ceiling');
// --- Lighter sandstone you can stand on ---
const SAND=['3','4','5','8'];
const slab=new PixelCanvas(152,22);slab.rect(0,0,152,22,'4');slab.rect(0,0,152,1,'1');slab.rect(0,1,152,2,'2');slab.rect(0,3,152,1,'5');
slab.rect(0,4,152,1,'g');slab.rect(0,17,152,1,'g');slab.rect(0,18,152,3,'5');slab.rect(0,20,152,2,'8');glyphRow(slab,3,152,5,12);
for(let n=0;n<40;n++){const x=rnd(150),y=5+rnd(12);if(slab.a[y][x]==='4')slab.px(x,y,'3');}for(const x of [0,76]){slab.rect(x,1,1,2,'4');slab.rect(x,18,1,3,'8');}save(slab,TOMB+'upper_floor');
function block(w,h,first){const c=new PixelCanvas(w,h);bricks(c,0,20,w,h-20,22,11,SAND);c.rect(0,4,w,16,'4');
 c.rect(0,1,w,1,'1');c.rect(0,2,w,2,'2');c.rect(0,4,w,1,'5');c.rect(0,5,w,1,'g');c.rect(0,18,w,1,'g');c.rect(0,19,w,1,'8');
 const room=w-6;glyphRow(c,4,4+room,6,12,first);c.rect(1,2,1,h,'2');c.rect(w-2,2,1,h,'5');c.rect(0,0,w,1,'K');c.rect(0,0,1,h,'K');c.rect(w-1,0,1,h,'K');return c;}
save(block(66,43,1),TOMB+'entrance_step');save(block(100,60,3),TOMB+'guard_block');
const pier=new PixelCanvas(32,114);bricks(pier,0,0,32,114,16,12,SAND);pier.rect(8,8,16,100,'4');pier.rect(8,8,1,100,'g');pier.rect(23,8,1,100,'g');pier.rect(8,8,16,1,'g');pier.rect(8,107,16,1,'g');
['ankh','sun','feather','eye','bird','ankh','sun'].forEach((g,i)=>carve(pier,g,Math.round(15.5-GLYPHS[g][0].length/2),12+i*13.5|0));
pier.rect(0,0,32,1,'K');pier.rect(0,1,32,1,'1');pier.rect(0,2,32,2,'2');pier.rect(0,4,32,1,'5');pier.rect(0,0,1,114,'K');pier.rect(31,0,1,114,'K');pier.rect(1,4,1,110,'2');pier.rect(30,4,1,110,'5');save(pier,TOMB+'dividing_wall');
// --- Far wall, columns, paintings ---
const back=new PixelCanvas(160,144);bricks(back,0,0,160,144,40,18,['a','e','e','f'],false);for(let n=0;n<60;n++)back.rect(rnd(157),rnd(144),1+rnd(3),1,rnd(3)?'f':'a');save(back,TOMB+'back_wall');
function column(h){const c=new PixelCanvas(36,h);
 for(let y=0;y<h;y++)for(let x=5;x<31;x++){const t=(x-5)/25,flute=(x-5)%5===4;c.px(x,y,flute?'j':t<.2?'j':t<.55?'i':t<.85?'h':'i');}
 for(let y=26;y<h-16;y+=38){c.rect(5,y,26,1,'j');c.rect(5,y+1,26,2,'u');c.rect(5,y+3,26,1,'v');c.rect(5,y+4,26,2,'u');c.rect(5,y+6,26,1,'j');}
 for(let y=0;y<20;y++){const half=y<4?18:Math.round(18-5*Math.pow((y-4)/16,.6));for(let x=18-half;x<18+half;x++)c.px(x,y,y<4?(y===3?'j':'h'):((x-18)/Math.max(1,half)*4+40|0)%2?'i':((y>>2)%2?'h':'v'));c.px(18-half,y,'j');c.px(17+half,y,'j');}
 c.rect(5,20,26,1,'j');c.rect(2,h-10,32,2,'h');c.rect(2,h-8,32,3,'i');c.rect(0,h-5,36,1,'h');c.rect(0,h-4,36,4,'i');return c;}
save(column(166),TOMB+'column_short');save(column(282),TOMB+'column_tall');
const FADED=['u','u','u'];
const sunArt=new PixelCanvas(150,40);for(const s of [-1,1])for(let f=0;f<3;f++){const len=68-f*16;for(let i=8;i<len;i++){const y=12+f*6+Math.sin(i/len*2.6)*-5+i*.06,h=5-(i%6===5?2:0);for(let j=0;j<h;j++)sunArt.px(75+s*i,y+j,i%6===5?'e':f===1?'v':j>3?'q':'u');}}
for(let y=-9;y<=9;y++)for(let x=-9;x<=9;x++){const d=Math.hypot(x,y);if(d<9.2)sunArt.px(75+x,15+y,d>7?'u':'q');}for(const s of [-1,1]){sunArt.limb(75+s*9,20,75+s*13,29,2,2,FADED,false);sunArt.rect(74+s*13,28,3,3,'u');}save(sunArt,TOMB+'painting_sun');
const weigh=new PixelCanvas(150,74);
function figure(x,dir,jackal){const P=i=>x+dir*i,l=(a,b,c1,d,w0,w1,k='u')=>weigh.limb(P(a),b,P(c1),d,w0,w1,[k,k,k],false);
 l(-2,48,-5,69,5,4);l(2,48,6,69,5,4);weigh.rect(Math.min(P(-5),P(1)),69,7,2,'u');weigh.rect(Math.min(P(6),P(12)),69,7,2,'u');l(0,38,0,54,10,14,'q');l(0,24,0,40,13,8);l(4,26,15,32,4,3);l(-4,26,-7,42,4,3);weigh.rect(P(0)-5,24,11,2,'v');
 for(let j=0;j<12;j++)for(let i=-4;i<5;i++)if(Math.hypot(i,(j-6)*.8)<4.6)weigh.px(P(i),11+j,'u');
 if(jackal){l(3,17,10,18,5,2);l(-2,12,-2,4,2,1);l(2,12,2,4,2,1);}else{l(-3,12,-5,24,5,4,'v');l(0,11,2,2,2,2,'q');}}
figure(22,1,true);figure(128,-1,false);weigh.rect(74,14,3,56,'u');weigh.rect(68,70,15,2,'u');weigh.rect(48,18,54,2,'u');for(const x of [50,99]){weigh.limb(x,20,x-5,38,1,1,FADED,false);weigh.limb(x,20,x+5,38,1,1,FADED,false);weigh.rect(x-7,38,15,2,'q');}weigh.rect(48,33,5,5,'q');weigh.limb(99,37,99,28,3,2,['v','v','v'],false);weigh.rect(0,72,150,1,'q');save(weigh,TOMB+'painting_weighing');
// --- Torch, 4 frames ---
const torch=new PixelCanvas(64,28);for(let f=0;f<4;f++){const c=new PixelCanvas(16,28);c.limb(8,17,8,26,4,2,['Z','z','z'],false);c.rect(4,15,9,2,'G');c.rect(5,17,7,1,'g');c.rect(6,22,5,1,'G');c.outline('K');
 for(let y=0;y<13;y++){const half=(1-Math.pow(1-y/13,1.3))*4.5*(1-Math.max(0,y-10)*.15),off=Math.sin(y*.7+f*1.57)*(13-y)*.16;for(let x=-5;x<=5;x++)if(Math.abs(x)<=half)c.px(8+x+off,2+y,Math.abs(x)>half-1?'P':y>8?'H':y>5?'Y':'F');}
 c.px(6+f*1.5,1+(f*5)%4,'F');torch.stamp(c,f*16,0);}save(torch,TOMB+'torch');
// --- Doorway out: gold frame, spirit light inside ---
const door=new PixelCanvas(52,74);for(let y=8;y<74;y++){const half=20+(y-8)*.04;door.rect(26-Math.round(half),y,Math.round(half)*2,1,'G');}
door.rect(2,0,48,2,'Y');door.rect(3,2,46,3,'G');for(let x=4;x<48;x+=4)door.rect(x,2,2,3,'B');door.rect(5,5,42,2,'g');door.rect(6,7,40,1,'z');
for(let y=8;y<74;y++)for(const x of [7,44])door.px(x,y,'g');for(let i=0;i<5;i++)for(const x of [8,40]){door.rect(x,14+i*12,3,5,'B');door.rect(x,20+i*12,3,1,'R');}
for(let y=14;y<74;y++)for(let x=13;x<39;x++){const d=Math.hypot((x-25.5)/13,(y-48)/34)+((x+y)%2)*.12;door.px(x,y,d<.35?'w':d<.62?'T':d<.95?'C':d<1.15?'t':'c');}
door.rect(12,13,28,1,'z');door.rect(12,13,1,61,'z');door.rect(39,13,1,61,'z');door.outline('K');save(door,TOMB+'doorway');
// --- Portal in the exit: two spiral arms turning inward. 12 frames make half a turn, then repeat. ---
const PF=12,portal=new PixelCanvas(26*PF,60);
for(let f=0;f<PF;f++)for(let y=0;y<60;y++)for(let x=0;x<26;x++){
 const dx=(x-12.5)/13,dy=(y-29.5)/30,r=Math.hypot(dx,dy),dither=((x+y)%2)*.16;
 const arm=Math.cos(2*Math.atan2(dy,dx)+5*Math.log(r+.12)+2*Math.PI*f/PF),glow=arm*.62+(1-r)*.75+dither;
 portal.px(f*26+x,y,r+dither*.4<.17?'w':glow>1.02?'w':glow>.62?'T':glow>.2?'C':glow>-.3?'t':'c');}
save(portal,TOMB+'portal');
// --- Passage in the other exits: a corridor lit from the far end, darker toward us. 4 flicker frames. ---
const passage=new PixelCanvas(26*4,60),TONES=['Y','1','2','3','4','5','6','7','8','f'];
// The far opening, and how bright each surface is at the door and at the far end
const FAR={left:9,right:16,top:17,bottom:41},LIT={floor:[.3,.98],wall:[.1,.62],ceiling:[0,.36]};
[0,.04,-.03,.02].forEach((flicker,f)=>{for(let y=0;y<60;y++)for(let x=0;x<26;x++){
 // How deep this pixel lies on each surface: 0 at the door, 1 at the far opening
 const side=x<13?(x+.5)/FAR.left:(25.5-x)/(25-FAR.right),ceiling=(y+.5)/FAR.top,floor=(59.5-y)/(59-FAR.bottom);
 const t=Math.min(side,ceiling,floor),dither=((x+y)%2)*.05;let k;
 if(t>=1)k=x===FAR.left||x===FAR.right||y===FAR.top?'g':Math.hypot((x-12.5)/4,(y-33)/13)+dither*3<.8+flicker*2?'H':'Y';
 else{
  const name=t===floor?'floor':t===side?'wall':'ceiling',[near,far]=LIT[name];
  const depth=t/(2.6-1.6*t); // evenly spaced stones look closer together farther away
  let light=near+(far-near)*Math.pow(t,1.2)+flicker*t+dither;
  if((depth*5)%1<.13&&depth>.06)light-=name==='floor'?.16:.12;
  if(name==='floor'&&Math.abs(x-12.5)>5+9*(1-t))light-=.12;
  // Dark seams where the surfaces meet
  if(name!=='floor'&&Math.abs(side-(y<30?ceiling:floor))<.075)light-=.2;
  k=TONES[Math.max(0,Math.min(9,Math.round(9-light*9)))];}
 passage.px(f*26+x,y,k);}});
save(passage,TOMB+'passage');
// --- Doorway in: the same frame with a stone slab shut behind you ---
const shut=new PixelCanvas(52,74);shut.stamp(door,0,0);
for(let y=14;y<74;y++)for(let x=13;x<39;x++){const j=(y-14)%12;shut.px(x,y,j===11?'f':j===0?'6':(x===13||x===38)?'8':'7');}
carve(shut,'jackal',20,30,'f','6');carve(shut,'ankh',23,48,'f','6');save(shut,TOMB+'doorway_shut');
// --- One-way platform: a thin gilded beam ---
const plat=new PixelCanvas(84,10);plat.rect(1,1,82,1,'Y');plat.rect(1,2,82,2,'G');plat.rect(1,4,82,1,'g');for(let x=5;x<80;x+=8){plat.rect(x,2,3,2,'B');plat.px(x+1,2,'T');}
for(const x of [8,70]){plat.rect(x,5,6,2,'Z');plat.rect(x+1,7,4,2,'z');}plat.outline('K');save(plat,GAME+'/levels/shared/one_way_platform');
// --- Trap: idle, warning, late warning, strike, retracting. Spikes match its real reach. ---
const FW=56,FH=58,GROUND=52,trap=new PixelCanvas(FW*5,FH);
[0,5,9,50,16].forEach((height,f)=>{const c=new PixelCanvas(FW,FH),hot=f===1||f===2||f===3;
 if(f===1||f===2)for(let y=GROUND-50;y<GROUND;y++)for(let x=2;x<54;x++){const up=(GROUND-y)/50;if(rnd(1000)<(f===1?45:95)*(1-up*.6))c.px(x,y,rnd(3)?'R':'P');}
 for(let i=0;i<6;i++){const x=6+i*8.8|0,h=height-(f===3?(i%2?5:0):0);for(let j=0;j<h;j++){const half=Math.min(2.5,j*.16+.3);for(let k=-3;k<=3;k++)if(Math.abs(k)<=half)c.px(x+k,GROUND-h+j,k>half-1?'H':k<0?'z':'Z');}if(h)c.px(x,GROUND-h,f===3?'w':'H');}
 if(height)c.outline('K');
 c.rect(1,GROUND-2,54,1,'3');c.rect(1,GROUND-1,54,5,'7');c.rect(1,GROUND+3,54,1,'f');c.rect(1,GROUND-2,1,6,'f');c.rect(54,GROUND-2,1,6,'f');
 for(let i=0;i<6;i++){const x=6+i*8.8|0;c.rect(x-3,GROUND-1,7,2,hot?'P':'r');c.rect(x-3,GROUND+1,7,1,hot?'R':'K');}
 trap.stamp(c,f*FW,0);});save(trap,GAME+'/hazards/pulse_trap');
