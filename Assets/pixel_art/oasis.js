// Draws the oasis around the sanctuary: dusk sky, dunes, cliffs, falling water
// and sand, ground with two pools, palms and smaller plants.
// Usage: node oasis.js <game folder>
const {PixelCanvas,PALETTE}=require('./pixel_canvas.js');
const plants=require('./plants.js');
const {rnd}=require('./stonework.js');
const OUT=process.argv[2]+'/sanctuary/art/',save=(c,f)=>c.save(OUT+f+'.png');
const BAYER=[[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]];
// Smooth bumps for dunes and rock, always the same for the same seed
const wave=(x,seed)=>Math.sin(x*.021+seed)*.55+Math.sin(x*.047+seed*2.3)*.3+Math.sin(x*.11+seed*4.1)*.15;
// --- Sky, one screen: night above, the last light on the horizon ---
const sky=new PixelCanvas(640,360),SKY=['!','?','~','^',':',';','<','>'],HORIZON=250;
for(let y=0;y<360;y++)for(let x=0;x<640;x++){const glow=Math.pow(Math.min(1,y/HORIZON),1.7)*7*(1-Math.abs(x-360)/1500);
 const i=Math.floor(glow+(BAYER[y%4][x%4]+.5)/16-.5+.5);sky.px(x,y,SKY[Math.min(7,Math.max(0,i))]);}
for(let n=0;n<120;n++){const x=rnd(640),y=rnd(150);if(rnd(150)<y)continue;sky.px(x,y,n%9===0?'S':n%3===0?'E':'D');if(n%27===0)for(const [i,j] of [[1,0],[-1,0],[0,1],[0,-1]])sky.px(x+i,y+j,'D');}
for(let j=-14;j<=14;j++)for(let i=-14;i<=14;i++)if(Math.hypot(i,j)<13.5&&Math.hypot(i-6,j+4)>12)sky.px(400+i,66+j,Math.hypot(i-6,j+4)<13.5?'s':'S');
save(sky,'sky');
// --- Far dunes and pyramids, dim enough to stay behind everything ---
const far=new PixelCanvas(720,150);
for(const [cx,top,half] of [[250,14,84],[352,38,58],[414,58,34]])for(let y=top;y<130;y++){const w=(y-top)/(116-top)*half;
 for(let x=Math.round(cx-w);x<=cx+w;x++){const lit=x<cx+w*.24;far.px(x,y,(y-top)%9===8&&(x*7+y)%5<3?(lit?'[':'('):lit?'(':'[');}}
for(let x=0;x<720;x++){const top=104-wave(x,1.4)*13;for(let y=Math.round(top);y<150;y++){const d=y-top;far.px(x,y,d<1.5?'|':d<9&&(BAYER[y%4][x%4])/16>d/9?'(':'[');}}
save(far,'dunes_far');
// --- Near dunes: a dark band the stations stand out against ---
const near=new PixelCanvas(820,130);
for(let x=0;x<820;x++){const top=30-wave(x,5.2)*20;for(let y=Math.round(top);y<130;y++){const d=y-top,ripple=(y*3+Math.round(wave(x*3,2)*6))%13===0&&(x>>3)%3;near.px(x,y,d<1.5?'(':d<14&&BAYER[y%4][x%4]/16>d/14?'[':ripple&&d>8?'[':'/');}}
save(near,'dunes_near');
// --- Cliff on the left, 174x360, mirrored for the right. Each ledge reaches further out ---
const LEDGES=[[46,84],[128,120],[214,143],[330,163]]; // [bottom of the step, how far it reaches]
const cliff=new PixelCanvas(174,360);
const reach=y=>{const i=LEDGES.findIndex(([b])=>y<b),step=i<0?LEDGES[3]:LEDGES[i],from=i<=0?0:LEDGES[i-1][0];const h=Math.min(1,(y-from)/7);return step[1]-5+h*5+Math.sin(y*.31)*1.6+Math.sin(y*.83)*1.2;};
for(let y=0;y<360;y++){const edge=Math.round(reach(y));const from=LEDGES.filter(([b])=>b<=y).pop()?.[0]??-20;
 for(let x=0;x<edge;x++){const column=Math.floor((x+Math.sin(y*.05+x*.1)*3)/13),crack=(x+Math.round(Math.sin(y*.09)*3))%13===0,layer=(y+Math.round(Math.sin(x*.12)*2))%29;
  let k=crack?'8':layer<2?'8':layer===2?'6':(column*7+Math.floor(y/29)*3)%5<2?'6':'7';
  if(x>edge-3)k='5';if(x===edge-1)k='4';if((x*13+y*7)%53===0)k='8';if(y-from<2&&x>14)k=y===from?'3':'5';cliff.px(x,y,k);}}
// Greenery hangs from the ledges near the water
for(const [b,r] of LEDGES.slice(0,3))for(let n=0;n<11;n++){let x=r-24+rnd(44);if(x>LEDGES[LEDGES.findIndex(([q])=>q===b)+1][1]-3)continue;const len=4+rnd(13);cliff.rect(x-2,b-2,5,2,'9');cliff.px(x,b-3,'0');for(let j=0;j<len;j++){if(j%4===3)x+=rnd(3)-1;cliff.px(x,b+j,j>len-3?'0':j%3?'9':'k');if(j%3===1)cliff.px(x+1,b+j,'k');}}
save(cliff,'cliff');
// --- Rock that closes the room off, 40x360, in front of the cliff ---
const rock=new PixelCanvas(40,360);
for(let y=0;y<360;y++){const edge=Math.round(34+Math.sin(y*.12)*1.7+Math.sin(y*.41)*1.3-((y>>4)%3===0?1:0));for(let x=0;x<edge;x++){const layer=(y+Math.round(Math.sin(x*.2)*2))%37;let k=layer<1?'f':layer===1?'7':(x+y*3)%71===0?'f':(Math.floor(y/37)*5+Math.floor((x+y*.2)/17))%3?'8':'e';if(x>=edge-2)k=x===edge-1?'6':'7';rock.px(x,y,k);}rock.px(edge,y,'K');}
save(rock,'rock');
// --- Falling water and sand. Both tile downward ---
const falls=new PixelCanvas(44,64);
for(let x=0;x<44;x++){const strand=(x*x*3+x*7)%11,length=[64,32,64,16,32][x%5],start=(x*23)%64;
 for(let y=0;y<64;y++){const rim=Math.min(x,43-x),t=((y+start)%length)/length;if((rim<2&&t<.6-rim*.25))continue;
  falls.px(x,y,rim<3?(t<.7?'c':'t'):strand<2?(t<.12?'w':t<.3?'T':t<.6?'C':'t'):strand<5?(t<.3?'C':'t'):strand<8?(t<.45?'t':'c'):t<.2?'t':'c');}}
save(falls,'waterfall');
const sand=new PixelCanvas(14,48);
for(let x=0;x<14;x++)for(let y=0;y<48;y++){const rim=Math.min(x,13-x),t=((y+(x*19)%48)%[48,24,16][x%3])/[48,24,16][x%3];if(rim<2&&t<(rim?.3:.62))continue;sand.px(x,y,t<.12?'H':t<.4?'1':t<.8?'2':'3');}
save(sand,'sandfall');
// --- Path of the sand down the cliff's ledges, 192x324 ---
// Every strand falls, turns outward across the heap below, and pours over the
// lip into the next fall. sand_flow.png is not a picture: red is the strand
// (its column in sandfall.png) and green how far along it a pixel lies, which
// flowing_sand.gdshader uses to run the sand along it.
const FALLS=[101,124,148,169],LANDINGS=[46,128,214,320],STRANDS=14,SHEET=6; // Middles, and the ledges below them
const flow=new PixelCanvas(192,324),heaps=new PixelCanvas(192,324),TILE=48;
const run=(x,y,strand,along)=>{const key=[strand,((Math.round(along)%TILE)+TILE)%TILE,0].map(v=>v.toString(16).padStart(2,'0')).join('');PALETTE[key]=key;flow.px(x,y,key);};
const start=(i,u)=>FALLS[i]-STRANDS/2+u,depth=u=>(1-(u+.5)/STRANDS)*SHEET;
// Top of the sliding sand: from the heap down to the lip, then bending over it
const surface=(i,x)=>{const ledge=LANDINGS[i],middle=FALLS[i],lip=i<3?FALLS[i+1]-STRANDS/2:middle+34;
 if(x<=middle)return ledge-12+Math.pow((middle-x)/7,2);
 if(x<=lip)return ledge-12+(i<3?6:12)*Math.pow((x-middle)/(lip-middle),i<3?1.4:1.1);return ledge-6+Math.pow((x-lip)/STRANDS,2)*13;};
const fallen=Array(STRANDS).fill(0),from=Array(STRANDS).fill(0);
FALLS.forEach((middle,i)=>{const left=middle-24,right=i<3?FALLS[i+1]-STRANDS/2:middle+34;
 for(let x=left;x<=right;x++){const top=x<middle-7?LANDINGS[i]-11*Math.pow(Math.max(0,Math.cos((middle-7-x)/17*Math.PI/2)),1.3):surface(i,x)+1.5;
  for(let y=Math.round(top);y<=LANDINGS[i]+(i===3?1:0);y++){const d=y-top;heaps.px(x,y,d<1?'1':d<3?'2':(x*3+y*5)%7?'3':'4');}}
 // Rock in the shade behind the fall, so no sky shows between it and the cliff
 if(i)for(let y=LANDINGS[i-1]+3;y<LANDINGS[i]-6;y++)heaps.rect(middle-11,y,6+(y%5===0?1:0),1,y%7?'7':'8');
 for(let u=0;u<STRANDS;u++){const x=start(i,u),end=surface(i,x)+depth(u);
  for(let y=Math.round(from[u]);y<end;y++){run(x,y,u,fallen[u]);fallen[u]+=i&&y-from[u]<14?1.4-(y-from[u])*.028:1;}}
 // Slower on the slope than in the air
 const far=i<3?start(i+1,STRANDS-1):middle+34;
 for(let x=start(i,0);x<=far;x++)for(let y=Math.round(surface(i,x));y<surface(i,x)+SHEET;y++){const u=Math.floor((1-(y+.5-surface(i,x))/SHEET)*STRANDS);if(u<0||u>=STRANDS||x<=start(i,u)||i<3&&x>=start(i+1,u)||i===3&&y>LANDINGS[3])continue;run(x,y,u,fallen[u]+(x-start(i,u))*1.5);}
 if(i<3)for(let u=0;u<STRANDS;u++){const x=start(i+1,u);from[u]=surface(i,x)+depth(u);fallen[u]+=(x-start(i,u))*1.5;}
});
save(flow,'sand_flow');save(heaps,'sand_heaps');
// --- Ground, 1056x48: sand over packed earth, sloping into a pool at both ends ---
// Its top is 4 pixels down, where the player stands. sanctuary.tscn has the same shape.
const ground=new PixelCanvas(1056,48),TOP=4,DEEP=32,BANK=[118,166];
const level=x=>{const d=Math.min(x,1055-x);return d<=BANK[0]?DEEP:d>=BANK[1]?TOP:DEEP+(TOP-DEEP)*(d-BANK[0])/(BANK[1]-BANK[0]);};
for(let x=0;x<1056;x++){const top=Math.round(level(x)),wet=top>TOP+3;for(let y=top;y<48;y++){const d=y-top,under=3+Math.round(wave(x*4,3)*2);
 let k=d===0?(wet?'2':'H'):d===1?(wet?'3':'1'):d<under+3?(wet?'4':'2'):d<under+5?(wet?'5':'3'):((x>>4)+(y>>3)*3)%4===0?'6':'7';
 if(d>=under+5){if((x+(y>>3)*7)%16===0||y%8===0)k='8';if((x*11+y*17)%61===0)k='5';}else if(d>2&&(x*5+y*11)%23===0)k=wet?'5':'1';ground.px(x,y,k);}}
// Paved path between the ankh and the portal, half covered by sand
for(let x=232;x<864;x++){const n=(x-232)%24,drift=wave(x*2.2,7)>.32;if(drift)continue;ground.px(x,4,'1');ground.rect(x,5,1,5,n===0?'5':'2');ground.px(x,5,n===0?'5':'1');ground.px(x,10,'5');}
// Grass, thick at the banks
for(let n=0;n<330;n++){const edge=n<230,side=rnd(2),d=edge?146+rnd(64):190+rnd(338),x=side?1055-d:d;const y=Math.round(level(x));if(y>TOP+7)continue;const h=2+rnd(edge?5:3),lean=rnd(3)-1;for(let j=0;j<h;j++)ground.px(x+(j>2?lean:0),y-1-j,j===h-1?'0':j%2?'9':'k');}
save(ground,'ground');
// --- Palms: a ringed trunk under drooping fronds. 150x170, feet in the middle ---
function palm(file,lean,height,seed){const c=new PixelCanvas(150,170),bx=75,by=169,cx=bx+lean,cy=by-height;
 const frond=(angle,len,dark)=>{const dx=Math.cos(angle),dy=-Math.sin(angle);let lx=cx,ly=cy;for(let s=0;s<=1;s+=1/len){const x=cx+dx*len*s,y=cy+dy*len*s*.75+len*(.5+Math.abs(dx)*.28)*s*s;
   const leaf=Math.round((1-Math.pow(Math.abs(s-.42)/.62,2))*(len*.17));for(let j=0;j<leaf;j++){const sway=Math.sign(dx)*Math.floor(j*.45);c.px(x+sway,y+j,dark?(j<2?'9':'k'):j===0?'0':j<leaf*.45?'9':'k');}
   c.px(x,y,dark?'9':'0');lx=x;ly=y;}};
 for(const a of [3.35,-.2,2.75,.4,2.2,.95])frond(a,44+((seed*a*10|0)%9+9)%9,true);
 for(let i=0;i<=height;i++){const t=i/height,x=bx+lean*t*t,y=by-i,w=9-t*4;for(let j=0;j<w;j++)c.px(x-w/2+j,y,i%7===0?'8':j<1.5?'Z':j>w-2.5?'8':i%7===1?'5':'z');}
 for(const [i,j] of [[-4,3],[1,5],[5,2]]){c.rect(cx+i-2,cy+j,4,4,'N');c.rect(cx+i-2,cy+j,2,2,'Z');c.px(cx+i+1,cy+j+3,'m');}
 for(const a of [3.1,.05,2.6,.55,2.05,1.1])frond(a,48+((seed*a*13|0)%11),false);save(c,file);}
palm('palm_tall',20,128,3);palm('palm_short',-13,84,5);
// --- Reeds, papyrus and lotus at the water's edge, with room to sway, and a lotus on the water ---
const reeds=new PixelCanvas(56,62);
[[-19,30],[-13,17],[-7,27],[-1,11],[6,24],[11,14],[16,29],[21,37]].forEach(([lean,top],i)=>{const x=28+lean*.55,x1=28+lean;plants.stem(reeds,x,61,x1,top,lean*.12,i%2?['9','k']:['0','9']);
 if(i%2)plants.umbel(reeds,x1,top,i===3?11:9,lean*.02);else if(i%4===2)plants.lotus(reeds,x1,top+3,11,lean*.015);else for(let j=0;j<7;j++)reeds.rect(x1-1,top+j,2,1,j<2?'Z':'z');});
for(let n=0;n<22;n++){const x=3+rnd(50),h=6+rnd(14);for(let j=0;j<h;j++)reeds.px(x+(j>h*.6?(n%3)-1:0),61-j,j>h-3?'0':n%2?'9':'k');}
save(reeds,'reeds');
const lotus=new PixelCanvas(30,13);lotus.rect(1,10,28,2,'9');lotus.rect(3,9,11,1,'0');lotus.rect(18,9,9,1,'0');lotus.rect(4,12,22,1,'k');
lotus.map(9,1,['.....S.....','..S.SwS.S..','..SSSwSSS..','S.sSSwSSs.S','sSsSSYSSsSs','.ssSYYYSss.','..ssYGYss..','...sssss...']);save(lotus,'lotus');
// --- Broken column, half swallowed by ivy: 40x130 ---
const col=new PixelCanvas(44,132);
for(let x=9;x<35;x++){const top=10+Math.round(Math.abs(Math.sin(x*.55))*7+(x>24?(x-24)*.9:0)),t=(x-9)/26;for(let y=top;y<126;y++)col.px(x,y,y<top+2?'4':(x-9)%6===5?'8':t<.22?'5':t<.62?'6':'7');}
for(const y of [44,84]){col.rect(8,y,28,1,'4');col.rect(8,y+1,28,4,'7');for(let x=10;x<34;x+=5)col.rect(x,y+2,3,2,'v');col.rect(8,y+5,28,1,'8');}
col.rect(4,122,36,2,'4');col.rect(4,124,36,4,'6');col.rect(1,128,42,1,'4');col.rect(1,129,42,3,'7');
for(let n=0;n<4;n++){let x=11+n*6+rnd(4);const end=40+rnd(60);for(let y=14+n*2;y<end;y++){if(y%5===0)x+=rnd(3)-1;col.px(x,y,'k');if(y%4===0){const s=y%8?1:-1;col.rect(x+s,y,2,2,'9');if(y%3===0)col.px(x+s,y,'0');}}}
save(col,'broken_column');
