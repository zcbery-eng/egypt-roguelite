// Draws the Sunken Temple: wet stone, columns, wall paintings, lamp and water.
// Usage: node temple.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const {rnd,GLYPHS,carve,bricks}=require('./stonework.js');
const GAME=process.argv[2],OUT=GAME+'/levels/temple/art/',SHARED=GAME+'/levels/shared/';
require('fs').mkdirSync(OUT,{recursive:true});
const save=(c,f)=>c.save(OUT+f+'.png');
const DARK=['O','Q','U','V'];
// Weeds hanging from an edge
function weeds(c,x0,x1,y,count,max){for(let n=0;n<count;n++){let x=x0+rnd(x1-x0);const len=2+rnd(max);for(let j=0;j<len;j++){if(j%3===2)x+=rnd(3)-1;c.px(x,y+j,j>len-2?'t':'c');}}}
// --- Stone to stand on. As tall as the deepest ledge; rooms show the top part they need ---
const stone=new PixelCanvas(128,240);bricks(stone,0,12,128,228,32,12,DARK);
stone.rect(0,0,128,1,'A');stone.rect(0,1,128,2,'I');stone.rect(0,3,128,1,'J');stone.rect(0,4,128,8,'M');stone.rect(0,11,128,1,'V');
// A band of waves under the edge
for(let x=0;x<128;x++){const w=[0,1,2,2,1,0,-1,-1][x%8];stone.px(x,7+w,'I');stone.px(x,8+w,'U');}
for(let x=31;x<128;x+=32)stone.rect(x,1,1,3,'J');weeds(stone,2,126,3,18,9);save(stone,'stone');
// Lit and shaded sides of ledges
const edge=new PixelCanvas(4,240);edge.rect(0,1,1,239,'J');edge.rect(1,4,1,236,'M');edge.rect(2,4,1,236,'M');edge.rect(3,1,1,239,'V');save(edge,'edge');
const wall=new PixelCanvas(32,96);bricks(wall,0,0,32,96,16,12,DARK);wall.rect(30,0,1,96,'O');wall.rect(31,0,1,96,'V');wall.rect(29,0,1,96,'U');save(wall,'wall');
const ceiling=new PixelCanvas(128,40);bricks(ceiling,0,0,128,28,32,14,DARK);ceiling.rect(0,28,128,1,'O');ceiling.rect(0,29,128,2,'U');ceiling.rect(0,31,128,1,'V');weeds(ceiling,2,126,31,16,8);save(ceiling,'ceiling');
// --- A wall hanging into the water, 32x300 ---
const hang=new PixelCanvas(32,300);bricks(hang,0,0,32,300,16,12,['I','J','M','U']);
hang.rect(7,150,18,128,'M');for(const x of [7,24])hang.rect(x,150,1,128,'g');for(const y of [150,277])hang.rect(7,y,18,1,'g');
['ankh','water','eye','water','feather','sun','water'].forEach((g,i)=>carve(hang,g,Math.round(15.5-GLYPHS[g][0].length/2),156+i*17,'V','I'));
hang.rect(0,284,32,1,'A');hang.rect(0,285,32,3,'I');hang.rect(0,288,32,1,'G');hang.rect(0,289,32,7,'J');for(let x=2;x<30;x+=6)hang.rect(x,291,3,3,'B');hang.rect(0,296,32,1,'g');hang.rect(0,297,32,3,'M');
hang.rect(0,0,1,300,'J');hang.rect(31,0,1,300,'V');weeds(hang,2,30,298,3,2);save(hang,'hanging_wall');
// --- Far wall with faint courses of waves ---
const back=new PixelCanvas(160,144);bricks(back,0,0,160,144,40,18,['X','x','x','y'],false);
for(let n=0;n<60;n++)back.rect(rnd(157),rnd(144),1+rnd(3),1,rnd(3)?'y':'X');save(back,'back_wall');
// --- Papyrus column: a bundle of stems under an open flower ---
const col=new PixelCanvas(44,282);
for(let y=34;y<282;y++)for(let x=9;x<35;x++){const t=(x-9)/26,groove=(x-9)%6===5;col.px(x,y,groove?'y':t<.2?'p':t<.7?'o':'p');}
for(let y=0;y<34;y++){const half=y<3?22:Math.round(22-9*Math.pow((y-3)/31,.55));for(let x=22-half;x<22+half;x++){const k=((x-22)/Math.max(1,half)*5+50|0)%2;col.px(x,y,y<3?(y===2?'p':'o'):k?'p':(y>>2)%3?'o':'v');}}
for(const y of [36,40,44])col.rect(9,y,26,2,'v');for(let y=100;y<262;y+=54){col.rect(9,y,26,1,'y');col.rect(9,y+1,26,3,'v');col.rect(9,y+4,26,1,'u');col.rect(9,y+5,26,1,'y');}
col.rect(5,272,34,2,'o');col.rect(5,274,34,3,'p');col.rect(2,277,40,1,'o');col.rect(2,278,40,4,'p');save(col,'column');
// --- Faded paintings: the sacred crocodile, and a boat on the river ---
const croc=new PixelCanvas(150,52);
for(let x=8;x<142;x++){const t=(x-8)/134; // tail left, snout right
 const top=t<.3?26-t*20:t<.68?20-Math.sin((t-.3)/.38*3.14)*5:t<.8?18:22+(t-.8)*10,bottom=t<.3?29+t*8:t<.68?33:t<.8?31:29;
 for(let y=Math.round(top);y<=bottom;y++)croc.px(x,y,y>bottom-3?'v':'o');if(x%5===0&&t<.78)croc.rect(x,Math.round(top)-2,2,2,'v');}
croc.rect(104,16,7,4,'o');croc.rect(107,17,2,2,'u');croc.rect(118,30,24,1,'y');for(let x=120;x<142;x+=4)croc.px(x,31,'u');
for(const x of [48,58,86,96]){croc.rect(x,32,4,8,'o');croc.rect(x,39,7,2,'v');}
for(let i=-6;i<=6;i++)for(let j=-6;j<=6;j++)if(Math.hypot(i,j)<6.3)croc.px(107+i,6+j,Math.hypot(i,j)>4.6?'u':'q');for(const s of [-1,1])croc.limb(107+s*2,15,107+s*9,3,2,2,['v','v','v'],false);
for(let x=0;x<150;x++)croc.px(x,46+[0,1,2,2,1,0,-1,-1][x%8],'v');save(croc,'painting_crocodile');
const boat=new PixelCanvas(150,64);
for(let x=12;x<138;x++){const t=(x-75)/63,y=48-Math.pow(Math.abs(t),3)*26,h=6-Math.abs(t)*3;boat.rect(x,y,1,Math.max(2,h),x%9===0?'v':'u');}
boat.rect(58,26,34,18,'o');boat.rect(56,23,38,3,'u');for(let x=61;x<90;x+=8)boat.rect(x,29,4,13,'q');
for(const [x,d] of [[40,1],[108,-1]]){boat.rect(x-2,28,5,16,'o');boat.rect(x-3,20,6,7,'u');boat.limb(x,31,x+d*12,26,2,2,['u','u','u'],false);boat.limb(x+d*12,20,x-d*14,58,1,1,['v','v','v'],false);}
for(let r=0;r<2;r++)for(let x=0;x<150;x++)boat.px(x,56+r*5+[0,1,2,2,1,0,-1,-1][(x+r*4)%8],'v');save(boat,'painting_boat');
// --- Lotus lamp with a spirit flame, 4 frames ---
const lamp=new PixelCanvas(64,28);for(let f=0;f<4;f++){const c=new PixelCanvas(16,28);c.rect(7,19,3,8,'G');c.px(7,19,'Y');c.rect(4,25,9,2,'g');
 c.map(3,12,['Y.G.G.G.g','YYGCGCGgg','.YGGGGGg.','..GGGGg..','...GGg...']);c.outline('K');
 for(let y=0;y<11;y++){const half=(1-Math.pow(1-y/11,1.3))*3.8,off=Math.sin(y*.7+f*1.57)*(11-y)*.16;for(let x=-4;x<=4;x++)if(Math.abs(x)<=half)c.px(8+x+off,2+y,Math.abs(x)>half-1?'t':y>7?'w':y>4?'T':'C');}
 lamp.stamp(c,f*16,0);}save(lamp,'lamp');
// --- Water: the body tiles 64x64, the surface has 8 stacked frames of 64x8 ---
const body=new PixelCanvas(64,64);body.rect(0,0,64,64,'c');
for(let k=0;k<4;k++)for(let x=0;x<64;x++){const y=k*16+5+Math.round(Math.sin((x/64)*Math.PI*4+k*1.7)*2.4+Math.sin((x/64)*Math.PI*2+k)*2);if((x+k*13)%32<19)body.px(x,(y+64)%64,'t');}
body.save(SHARED+'water_body.png');
const surface=new PixelCanvas(64,64);
for(let f=0;f<8;f++)for(let x=0;x<64;x++){const a=f/8*Math.PI*2,y=3.5+Math.sin(x/64*Math.PI*4+a)*1.1+Math.sin(x/64*Math.PI*6-a)*.7,top=Math.round(y);
 for(let j=top;j<8;j++)surface.px(x,f*8+j,j===top?((x+f*3)%16<5?'w':'T'):j===top+1?'C':'t');}
surface.save(SHARED+'water_surface.png');
// --- Plain bricks for below the stone, where a ledge goes deeper than that ---
const under=new PixelCanvas(128,96);bricks(under,0,0,128,96,32,12,DARK);save(under,'brick');
