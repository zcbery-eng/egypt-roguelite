// Draws the temple priest's sheet (one animation per row, 112x80 frames) and its bolt of water.
// Usage: node temple_priest.js <priest.png> <water_bolt.png> [preview.png]
const {PixelCanvas}=require('./pixel_canvas.js');
const FW=112,FH=80,COLS=8,GROUND=70,CX=40; // the body is drawn around x=40, feet on y=70
const SKIN=['N','n','m'],MASK=[
 '......99............','.....9009...........','....990009..........','...9990YY99.........',
 '..99999YK99990......','..9999999999999000..','..k999999999999999000','..k9999999999999999kk',
 '..kk9S.S.S.S.S.S.S..','..kkkRRRRRRRRRR.....','..kkk99999999999999.','...kkLLLLLLLLLLLL...'];
const recolor=(rows,map)=>rows.map(r=>[...r].map(k=>map[k]||k).join(''));
// Everything is relative to the standing pose. fall: 0 standing to 1 an empty robe on the floor.
function draw({x=0,y=0,hand=[56,46],far=[34,52],staff=0,sway=0,headX=0,headY=0,orb=0,eyes='normal',step=0,fall=0,dropped=false}={}){
 const c=new PixelCanvas(FW,FH,FW/2-CX,FH-GROUND-2,GROUND);
 const top=34+y,height=GROUND-top;
 // Staff: bronze, with a gold crescent that holds the spell
 const drawStaff=(hx,hy,lean,up,down)=>{for(let i=-up;i<=down;i++){const px=hx+lean*-i;c.px(px,hy+i,i%7===0?'G':'Z');c.px(px+1,hy+i,'z');}
  const tx=Math.round(hx+lean*up),ty=hy-up;c.map(tx-4,ty-7,['Y.......G','YG.....Gg','YG.....Gg','.GG...Gg.','..GGGGg..','...gGg...']);
  if(orb>0){const r=orb;for(let j=-r-1;j<=r+1;j++)for(let i=-r-1;i<=r+1;i++){const d=Math.hypot(i,j);if(d<=r+.3)c.px(tx+i,ty-6+j,d<r*.45?'w':d<r*.8?'T':'C');}}
  else c.rect(tx-1,ty-6,3,2,'t');return [tx,ty-6];};
 if(fall<1){
  // Far arm
  c.limb(35+x,37+y,far[0],far[1],4,3,['n','m','m'],false);
  // Robe, wider toward the hem, with folds
  for(let j=0;j<height;j++){const t=j/height,half=7+t*5+Math.max(0,t-.8)*8,mid=40+x*(1-t)+sway*t*t;
   for(let i=-Math.round(half);i<=Math.round(half);i++){const f=(i+half)/(2*half),fold=Math.sin(i*.9+step+t*2);
    c.px(mid+i,top+j,f<.2?'l':fold>.75&&t>.25?'l':f<.5?'L':f>.86&&t<.9?'H':'W');}
   if(j>=height-3)for(let i=-Math.round(half);i<=Math.round(half);i++)c.px(mid+i,top+j,j===height-3?'g':(i&3)===0?'Y':'B');}
  // Sash and its hanging end
  for(let i=-9;i<=9;i++)c.rect(40+x*.6+i,52+y*.6,1,3,i%5===0?'G':i<0?'c':'t');
  for(let j=0;j<13;j++)c.rect(44+x*.5+sway*j/24,55+y*.6+j,4,1,j>10?'G':j%4===3?'c':'t');
  // Broad collar
  c.map(31+x,33+y,['..GYTYGYTYGYTYG...','.gGTGYTGYTGYTGYG..','..gGGTGGYTGGTGG...','....gGGGGGGGGg....']);
 }else c.map(24,GROUND-7,['......LLWWL.........','...LLWWWWWWLL..WL...','..LWWLWWWLWWWWWWWL..','.lLWWLLWWLLWWWWLWWL.','lLLWWLLWWLLWWWLLWWWL','lLgggggggLLLgggggLLL','lBBYBBBYBBBLBBYBBBYl']);
 // Mask, with a lapis and gold headcloth behind it
 const hx=30+x+headX,hy=19+y+headY;
 if(!dropped){for(let j=0;j<18;j++)c.rect(hx-1+(j<3?3-j:0),hy+3+j,j<10?7:5,1,j%3===2?'G':j%3?'B':'b');}
 c.map(hx,hy,eyes==='out'?recolor(MASK,{Y:'k'}):eyes==='bright'?recolor(MASK,{Y:'w',K:'T'}):MASK);
 // Near arm and staff
 if(dropped)for(let i=0;i<34;i++){c.px(38+i,GROUND-1,'Z');c.px(38+i,GROUND,'z');}
 else{const sx=43+x,sy=37+y;drawStaff(hand[0],hand[1],staff,26,Math.min(23,GROUND-hand[1]));
  const ex=(sx+hand[0])/2+(hand[1]<sy?2:0),ey=(sy+hand[1])/2+(hand[1]<sy?3:4);
  c.limb(sx,sy,ex,ey,5,4,SKIN,false);c.limb(ex,ey,hand[0],hand[1],4,3,SKIN,false);
  c.rect((ex+hand[0])/2-1,(ey+hand[1])/2-1,3,3,'G');c.rect(hand[0]-1,hand[1]-1,4,4,'N');}
 c.outline('K');
 return c;
}
const seq=(n,f)=>[...Array(n)].map((_,i)=>f(i));
const ROWS={
 idle:seq(4,i=>({y:[0,1,1,0][i],headY:[0,0,1,0][i],hand:[56,46+[0,1,1,0][i]],step:i*.2})),
 walk:seq(8,i=>{const a=i*Math.PI/4;return {x:1,y:Math.round(Math.abs(Math.sin(a))),hand:[56,46+Math.round(Math.abs(Math.sin(a)))],sway:Math.sin(a)*3,step:a,far:[34+Math.round(Math.sin(a)*2),52]};}),
 windup:[{x:-1,hand:[55,40],orb:1},{x:-1,hand:[54,35],orb:2,far:[31,46],headY:-1},{x:-2,hand:[53,32],orb:3,far:[28,38],headY:-1,sway:-1,eyes:'bright'},{x:-2,hand:[53,31],orb:4,far:[26,33],headY:-1,sway:-2,eyes:'bright'}],
 strike:[{x:4,y:2,headX:1,hand:[60,42],staff:.7,sway:-4,far:[27,50],eyes:'bright'},{x:4,y:2,headX:1,hand:[60,43],staff:.75,sway:-3,far:[27,51]}],
 recover:[{x:3,y:3,headX:1,headY:1,hand:[59,45],staff:.5,far:[30,54],sway:-1},{x:3,y:4,headX:1,headY:2,hand:[58,47],staff:.25,far:[31,55]},{x:2,y:3,headY:2,hand:[57,47],staff:.1,far:[32,54]},{x:1,y:1,hand:[56,46]}],
 stagger:[{x:-6,y:1,headX:-3,headY:-1,hand:[50,38],staff:-.5,far:[22,38],sway:5},{x:-5,y:3,headX:-2,hand:[50,42],staff:-.35,far:[23,46],sway:3},{x:-2,y:2,headY:1,hand:[53,45],staff:-.1,far:[29,52],sway:1}],
 death:[{x:-6,y:2,headX:-3,hand:[50,38],staff:-.5,far:[22,40],sway:5,eyes:'out'},{x:-3,y:12,headY:2,eyes:'out',far:[26,58],dropped:true},{x:0,y:24,headY:3,eyes:'out',far:[28,66],dropped:true},{fall:1,y:38,headX:3,eyes:'out',dropped:true},{fall:1,y:39,headX:5,eyes:'out',dropped:true}]};
const sheet=new PixelCanvas(FW*COLS,FH*Object.keys(ROWS).length);
Object.values(ROWS).forEach((frames,r)=>frames.forEach((p,i)=>sheet.stamp(draw(p),i*FW,r*FH)));
sheet.save(process.argv[2]);
// --- Bolt: a wobbling ball of water, 4 frames of 20x20. Round, so it can fly at any angle ---
const bolt=new PixelCanvas(80,20);
for(let f=0;f<4;f++){const c=new PixelCanvas(20,20);
 for(let j=-9;j<=9;j++)for(let i=-9;i<=9;i++){const a=Math.atan2(j,i),r=6.6+Math.sin(a*3+f*1.57)*.45,d=Math.hypot(i,j);
  if(d<=r)c.px(10+i,10+j,d<r*.38?'w':d<r*.66?'T':d<r*.88?'C':'t');}
 const s=f*1.57;c.px(10+Math.cos(s)*4,10+Math.sin(s)*4,'w');c.outline('K');bolt.stamp(c,f*20,0);}
bolt.save(process.argv[3]);
if(process.argv[4])sheet.save(process.argv[4],{scale:2,background:'111d23'});
