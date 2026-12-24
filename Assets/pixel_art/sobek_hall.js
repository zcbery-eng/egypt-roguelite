// Draws what is special to the Hall of Sobek: water gauges, spouts and their streams.
// Usage: node sobek_hall.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const {rnd,bricks,GLYPHS,carve}=require('./stonework.js');
const OUT=process.argv[2]+'/levels/temple/art/',save=(c,f)=>c.save(OUT+f+'.png');
// --- Gauge: a carved pillar with a scale, 36x150. One notch every 10 pixels ---
const g=new PixelCanvas(36,150);bricks(g,0,0,36,150,36,15,['M','O','Q','U'],false);
g.rect(0,0,36,3,'J');g.rect(0,3,36,1,'U');g.rect(0,0,1,150,'J');g.rect(35,0,1,150,'V');
g.rect(11,8,14,142,'V');g.rect(12,8,12,142,'Q');g.rect(11,8,1,142,'g');g.rect(24,8,1,142,'g');g.rect(11,7,14,1,'G');
for(let y=20,i=0;y<148;y+=10,i++){const w=i%3===0?10:5;g.rect(13,y,w,1,'G');g.rect(13,y+1,w,1,'g');}
['water','ankh','water','eye','water','feather','water'].forEach((n,i)=>{carve(g,n,2,14+i*19,'V','O');carve(g,n,27,14+i*19,'V','O');});
save(g,'water_gauge');
// --- Pointer: a gold crocodile's head on a slider, 30x13. Its tip marks the level ---
const p=new PixelCanvas(32,15);p.rect(4,4,24,7,'G');p.rect(4,4,24,2,'Y');p.rect(4,10,24,1,'g');
p.rect(1,6,3,3,'G');p.rect(28,6,3,3,'G');p.rect(13,5,6,5,'B');p.rect(14,6,4,3,'T');p.px(15,6,'w');for(const x of [7,10,21,24])p.rect(x,6,1,3,'g');p.outline('K');save(p,'gauge_pointer');
// --- Spout: a stone crocodile's head seen from the front, 40x40 ---
const s=new PixelCanvas(40,40);bricks(s,2,2,36,36,18,12,['M','O','Q','U'],false);for(const [x,y,w,h,k] of [[2,2,36,2,'I'],[2,36,36,2,'V'],[2,2,2,36,'J'],[36,2,2,36,'V']])s.rect(x,y,w,h,k);
for(let y=7;y<33;y++){const half=y<13?11:y<18?9:y<28?7+(y-18)*.25:9-(y-28);for(let x=-Math.round(half);x<=half;x++)s.px(20+x,y,x<-half+2?'I':x>half-2?'O':(x+y*3)%7===0?'M':'J');}
for(const d of [-1,1]){s.rect(20+d*7-2,6,5,5,'I');s.rect(20+d*7-1,8,3,2,'T');s.px(20+d*7,8,'w');s.px(20+d*3,18,'V');}
s.rect(14,23,13,9,'K');s.rect(15,24,11,7,'V');for(let x=14;x<27;x+=3){s.px(x,23,'S');s.px(x+1,31,'S');}s.outline('K');save(s,'spout');
// --- Falling water, tiles upward: 14x32 ---
const w=new PixelCanvas(14,32);for(let y=0;y<32;y++)for(let x=0;x<14;x++){const e=Math.min(x,13-x);if(e===0&&(y*5+x)%7<3)continue;const n=(x*7+Math.floor((y+x*11)/8)*5)%9;w.px(x,y,e<2?'t':n<2?'w':n<4?'T':n<7?'C':'t');}save(w,'spout_stream');
