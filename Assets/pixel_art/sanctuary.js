// Draws the sanctuary: the ankh the player returns to, weapon stands, the
// weapons resting on them, the shrine, papyrus in a pot, the ankh used as
// currency, and the air dash's medallion.
// Usage: node sanctuary.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const {khopesh}=require('./khopesh.js'),{dagger}=require('./dagger.js'),{spear}=require('./spear.js');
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
const long=new PixelCanvas(48,28);spear(long,20,17,-10,19,47);long.outline('K');long.save(GAME+'/weapons/spear/stand.png');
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
// --- Shrine: a gilded cabinet, its doors open on a spirit light above an offering bowl ---
const shrine=new PixelCanvas(64,74);
plinth(shrine,1,62,62,12);for(let x=7;x<57;x+=6)shrine.rect(x,67,3,3,'B');
// Cavetto roof with a winged sun
shrine.rect(9,4,46,2,'Y');shrine.rect(10,6,44,3,'G');for(let x=11;x<53;x+=4)shrine.rect(x,6,2,3,'B');shrine.rect(12,9,40,2,'g');
shrine.rect(13,11,38,51,'G');shrine.rect(13,11,2,51,'Y');shrine.rect(49,11,2,51,'g');
for(let i=0;i<10;i++){shrine.px(30-i,14+(i>>2),'B');shrine.px(33+i,14+(i>>2),'B');shrine.px(30-i,15+(i>>2),'t');shrine.px(33+i,15+(i>>2),'t');}
shrine.rect(30,13,4,4,'P');shrine.rect(31,13,2,1,'F');
// Light inside, brightest behind the bowl
for(let y=20;y<62;y++)for(let x=20;x<44;x++){const d=Math.hypot((x-31.5)/13,(y-46)/26)+((x+y)%2)*.1;shrine.px(x,y,d<.3?'T':d<.6?'C':d<.95?'t':'c');}
shrine.rect(19,19,26,1,'z');shrine.rect(19,19,1,43,'z');shrine.rect(44,19,1,43,'z');
// Doors folded back, each with a carved ankh
for(const x of [2,51]){shrine.rect(x,17,11,45,'Z');shrine.rect(x,17,11,1,'Y');shrine.rect(x,17,1,45,x<9?'G':'z');shrine.rect(x+10,17,1,45,'z');
 shrine.map(x+3,30,['.GGG.','.G.G.','.GGG.','GGGGG','..G..','..G..','..G..']);}
// Offering bowl
shrine.rect(29,54,6,8,'g');shrine.rect(27,60,10,2,'G');shrine.rect(23,49,18,2,'Y');shrine.rect(24,51,16,2,'G');shrine.rect(26,53,12,1,'g');
shrine.map(27,43,['.YY..YY.','.YY..YY.','YYYYYYYY','..Y..Y..','..Y..Y..','..Y..Y..']);
shrine.outline('K');shrine.save(OUT+'shrine.png');
// --- Air dash medallion: a wing swept back by the wind ---
const dash=new PixelCanvas(20,20);
for(let y=0;y<20;y++)for(let x=0;x<20;x++){const d=Math.hypot(x-9.5,y-9.5);if(d<9.9)dash.px(x,y,d>8.9?'K':d>7.9?(x+y<17?'Y':'G'):'b');}
dash.map(4,5,['.......HH...','.TTTTTHHHH..','........HHH.','..CCCCCHHHHH','........HHH.','.TTTTTHHHH..','.......HH...','............','...CCCC.....']);
require('fs').mkdirSync(GAME+'/progress/unlocks',{recursive:true});dash.save(GAME+'/progress/unlocks/air_dash.png');
