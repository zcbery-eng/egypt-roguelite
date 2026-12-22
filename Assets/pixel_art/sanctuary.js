// Draws the sanctuary: the ankh the player returns to, weapon stands, the
// weapons resting on them, papyrus in a pot, and the ankh used as currency.
// Usage: node sanctuary.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const {khopesh}=require('./khopesh.js'),{dagger}=require('./dagger.js');
const GAME=process.argv[2],OUT=GAME+'/sanctuary/art/';
require('fs').mkdirSync(OUT,{recursive:true});
// Sandstone block with a lit top edge and a gold band
function plinth(c,x,y,w,h){c.rect(x,y,w,h,'4');c.rect(x,y,w,1,'1');c.rect(x,y+1,w,2,'2');c.rect(x,y+3,w,1,'5');c.rect(x,y+h-2,w,2,'5');
 c.rect(x,y+4,1,h-4,'3');c.rect(x+w-1,y+3,1,h-3,'5');}
// --- Ankh of return: a gold ankh inlaid with turquoise, on two steps ---
const ankh=new PixelCanvas(84,112);
plinth(ankh,2,100,80,12);plinth(ankh,14,88,56,12);
for(let x=20;x<64;x+=6){ankh.rect(x,93,3,3,'t');ankh.px(x,93,'C');}
const MID=41.5;
// Loop: an egg-shaped ring, narrower where it meets the arms
for(let y=0;y<52;y++)for(let x=16;x<68;x++){const t=(y-2)/46,half=17*Math.sin(Math.PI*Math.min(1,Math.max(0,t)*.82+.09)),inner=half-7;
 if(t<0||t>1)continue;const d=Math.abs(x-MID);const isIn=d<inner&&y>8&&y<42;
 if(d<=half&&!isIn){const edge=half-d<1.5||y<4,near=d-inner<1.5&&y>7&&y<43;ankh.px(x,y,edge?(x<MID?'Y':'g'):near?'g':Math.abs(d-(half+Math.max(inner,0))/2)<1.2?'C':'G');}}
ankh.rect(36,44,12,44,'G');ankh.rect(36,44,2,44,'Y');ankh.rect(46,44,2,44,'g');ankh.rect(41,50,2,36,'C');
for(let i=0;i<30;i++){const h=4+Math.round(i*.12);for(const s of [-1,1]){const x=Math.round(MID+s*(6+i)-.5);if(i>27)continue;
 ankh.rect(x,50-h,1,h*2,'G');ankh.px(x,50-h,'Y');ankh.px(x,49+h,'g');if(i<24)ankh.rect(x,49,1,2,'C');if(i===27)ankh.rect(x,50-h,1,h*2,s<0?'Y':'g');}}
ankh.rect(38,46,8,8,'B');ankh.rect(40,48,4,4,'T');
ankh.outline('K');ankh.save(OUT+'ankh.png');
// --- Weapon stand: pedestal with two bronze prongs ---
const stand=new PixelCanvas(48,40);
plinth(stand,4,32,40,8);plinth(stand,9,16,30,16);stand.rect(9,20,30,1,'G');stand.rect(9,28,30,1,'g');
for(let x=12;x<36;x+=6){stand.rect(x,23,3,3,'B');}
for(const x of [13,33]){stand.rect(x,4,2,12,'Z');stand.px(x+1,4,'z');stand.rect(x-2,3,2,3,'Z');stand.rect(x+2,3,2,3,'z');stand.rect(x-1,6,4,1,'z');}
stand.outline('K');stand.save(OUT+'weapon_stand.png');
// --- Weapons at rest, drawn to lie across the prongs ---
const curved=new PixelCanvas(48,28);khopesh(curved,12,16,-12);curved.outline('K');curved.save(GAME+'/weapons/khopesh/stand.png');
const pair=new PixelCanvas(48,28);dagger(pair,18,22,-52);dagger(pair,29,22,-128);pair.outline('K');pair.save(GAME+'/weapons/daggers/stand.png');
// --- Papyrus in a clay pot ---
const plant=new PixelCanvas(44,72);
[[-13,16],[-7,6],[0,1],[7,8],[14,18]].forEach(([lean,top],i)=>{const x1=22+lean;
 plant.limb(22+lean*.2,56,x1,top+7,2,1,i%2?['t','t','c']:['C','t','c'],false);
 for(let a=-5;a<=5;a++){const len=7-Math.abs(a)*.35;for(let r=1;r<len;r+=.6)plant.px(x1+Math.sin(a*.27)*r,top+7-Math.cos(a*.27)*r,r>len-1.6?'G':a%2?'t':'C');}});
for(let y=54;y<72;y++){const half=y<57?9:Math.round(8+3*Math.sin((y-57)/15*Math.PI*.8));for(let x=-half;x<half;x++)plant.px(22+x,y,x<-half+2?'n':x>half-4?'m':'N');}
plant.rect(13,54,18,1,'W');plant.rect(12,61,20,1,'B');plant.rect(12,63,20,1,'G');
plant.outline('K');plant.save(OUT+'papyrus.png');
// --- The ankh players collect, 11x15 ---
const coin=new PixelCanvas(11,15,1,1);
coin.map(0,0,['..YYGG...','.YG..Gg..','.YG..Gg..','.YG..Gg..','..YGGg...','YYYTTGGGg','GGGtTGGgg','...YG....','...YG....','...YG....','...YG....','...YG....','..YYGg...']);
coin.outline('K');require('fs').mkdirSync(GAME+'/progress',{recursive:true});coin.save(GAME+'/progress/ankh.png');
