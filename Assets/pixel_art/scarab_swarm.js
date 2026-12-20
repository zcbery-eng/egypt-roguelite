// Draws the scarab swarm's sprite sheet: one animation per row, 80x40 frames.
// Usage: node scarab_swarm.js <output.png> [preview.png]
const {PixelCanvas}=require('./pixel_canvas.js');
const FW=80,FH=40,COLS=8,GROUND=35;
// One scarab facing right: lapis wing cases with gold trim and a dark head.
const SHELL=['...GYYYG....','..GBBYBBGG..','.GBBBYBBBGEE','.GBbbGbbBGDw','.ggggggggGDD'];
const BACK=['..Z..Z..Z...','..zZ.zZ.zZ..','.gzzgzzgzzDD','.GBbbGbbBGDK','..GBBYBBGGD.','...GGGGG....'];
const LEGS=[['..Z..Z...Z..','.Z..Z.....Z.'],['...Z..Z.Z...','...Z.Z...Z..']];
const WINGS=[['WW..........','.LWWW.......','...LWWW.....'],['............','............','LWWWWWW.....']];
// pose: crawl, fly or back. hot: the danger glow before a rush.
function scarab(c,x,y,{pose='crawl',step=0,hot=false}={}){
 const recolor=rows=>hot?rows.map(r=>r.replace(/B/g,'P').replace(/b/g,'R')):rows;
 const b=new PixelCanvas(16,13,2,4);
 if(pose==='back')b.map(0,1,recolor(BACK));
 else{
  b.map(0,0,recolor(SHELL));if(pose==='crawl')b.map(0,5,LEGS[step&1]);
  if(pose==='fly')b.map(-1,-2,WINGS[step&1]);
 }
 b.outline('K');
 c.stamp2(b,Math.round(x)-8,Math.round(y)-10);
}
class Frame extends PixelCanvas{stamp2(o,x,y){o.a.forEach((r,j)=>r.forEach((k,i)=>{const X=x+i,Y=y+j;if(k&&X>=0&&Y>=0&&X<this.w&&Y<=GROUND)this.a[Y][X]=k;}));}}
const HOME=[-17,-9,-1,7,15]; // resting places, back to front
function frame(list,dust=[]){
 const c=new Frame(FW,FH);
 for(const [x,y,o] of list)scarab(c,FW/2+x,GROUND-y,o);
 for(const [x,y,k] of dust)if(FW/2+x>=0&&FW/2+x<FW)c.a[GROUND-y][FW/2+x]=k;
 return c;
}
const crawl=(i,spread,amount)=>frame(HOME.map((x,n)=>[x*spread+Math.sin((i/4+n*.7)*Math.PI)*amount,0,{step:i+n}]));
const pile=(i)=>{const t=(i+1)/4,hot=i>=1,o=n=>({step:i+n,hot});return frame([
 [-3,10*t,o(1)],[2,5*t,o(2)],...[0,2,4].map(n=>[(HOME[n])*(1-.45*t)-3*t,0,o(n)])]);};
const rush=i=>frame([0,1,2,3,4].map(n=>[-24+n*11+((i+n)%3)-1,n===4?1:[1,4,2,5][(n+i)%4],{pose:'fly',step:i+n,hot:true}]),
 [0,1,2,3,4].map(n=>[-32+((i*5+n*7)%16),(i+n*2)%5,n&1?'l':'s']));
const SPREAD=[-28,-15,-2,12,26];
const LIFT=[.5,1.5,.9,1.7,.4];
const ROWS={
 idle:[0,1,2,3].map(i=>crawl(i*2,1,.6)),
 walk:[...Array(8)].map((_,i)=>crawl(i,1.1,1.4)),
 windup:[0,1,2,3].map(pile),
 strike:[...Array(8)].map((_,i)=>rush(i)),
 recover:[0,1,2,3].map(i=>{const t=[1,.95,.8,.6][i];return frame(SPREAD.map((x,n)=>[x*t,0,{pose:n%2===1&&i<3?'back':'crawl',step:i+n}]));}),
 stagger:[0,1,2].map(i=>{const h=[9,6,1][i],s=[.75,1,1][i];return frame(SPREAD.map((x,n)=>[x*s,Math.round(h*LIFT[n]),{pose:n&1?'back':'fly',step:i+n}]));}),
 death:[0,1,2,3,4].map(i=>{const h=[10,12,6,0,0][i],s=[.6,.9,1.1,1.15,1.15][i],left=i===4?[1,2,4]:[0,1,2,3,4];return frame(left.map(n=>[SPREAD[n]*s,Math.round(h*LIFT[n]),{pose:i<2&&!(n&1)?'fly':'back',step:i+n}]));})};
const sheet=new PixelCanvas(FW*COLS,FH*Object.keys(ROWS).length);
Object.values(ROWS).forEach((frames,r)=>frames.forEach((f,i)=>sheet.stamp(f,i*FW,r*FH)));
sheet.save(process.argv[2]);
if(process.argv[3])sheet.save(process.argv[3],{scale:3,background:'2a2420'});
