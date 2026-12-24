// Draws what the player uses in the oasis: the ankh they return to, lotus
// pedestals and the weapons above them, the shrine, the portal's arch, papyrus,
// the ankh used as currency, and the air dash's medallion. They share weathered
// sandstone, gold inlay, ivy and turquoise light.
// Usage: node sanctuary.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const {khopesh}=require('./khopesh.js'),{dagger}=require('./dagger.js'),{spear}=require('./spear.js');
const plants=require('./plants.js');
const GAME=process.argv[2],OUT=GAME+'/sanctuary/art/';
require('fs').mkdirSync(OUT,{recursive:true});
// Boulder lit from the upper left
function boulder(c,cx,cy,rx,ry){for(let y=Math.floor(-ry);y<=ry;y++)for(let x=Math.floor(-rx);x<=rx;x++){const bump=Math.sin((cx+x)*.9+(cy+y)*.5)*.05+Math.sin((cx+x)*.37-(cy+y)*.8)*.05;
 const nx=x/rx,ny=y/ry,r=Math.pow(Math.abs(nx),2.6)+Math.pow(Math.abs(ny),2.6)+bump;if(r>1)continue;const light=-nx*.45-ny*.85+bump*2.4+((x+y)%2?.05:0);
 c.px(cx+x,cy+y,r>.86&&light<.1?'5':light>.72?'1':light>.3?'2':light>-.15?'3':light>-.6?'4':'5');}}
// Ivy hanging down from a point, and tufts of grass on the ground
function ivy(c,x,y,length,seed){for(let j=0;j<length;j++){if(j%4===3)x+=((seed*7+j*5)%3)-1;c.px(x,y+j,'k');if(j%3===0){const s=(j+seed)%2?1:-2;c.rect(x+s,y+j,2,2,'9');c.px(x+s,y+j,'0');}}c.rect(x-1,y+length-1,2,2,'0');}
function grass(c,x0,x1,ground,height,seed){for(let x=x0;x<x1;x++){const h=((x*13+seed*7)%11)*height/11|0,lean=(x*5+seed)%3-1;for(let j=0;j<h;j++)c.px(x+(j>h*.6?lean:0),ground-j,j===h-1?'0':x%2?'9':'k');}}
function bloom(c,x,y){c.map(x-4,y-4,['....S....','.S.SwS.S.','.SSSwSSS.','sSsSYSsSs','.ssYYYss.']);c.rect(x-5,y+1,11,1,'9');}
// --- Ankh of return: weathered stone edged in gold, its inlay still alight, on an old dais. 88x116 ---
const ankh=new PixelCanvas(88,116),MID=43.5,ARM=52,FOOT=99;
const distance=(isIn,x,y,far)=>{let best=far;for(let j=-far;j<=far;j++)for(let i=-far;i<=far;i++){const d=Math.hypot(i,j);if(d<best&&!isIn(x+i,y+j))best=d;}return best;};
// Loop: a drop, pointed where it meets the arms. Arms and shaft widen toward their ends
const drop=(x,y)=>{const half=y<21?20*Math.sqrt(Math.max(0,1-Math.pow((y-21)/19,2))):20*Math.pow(Math.max(0,Math.cos((y-21)/33*Math.PI/2)),.85);return y>=2&&y<54&&Math.abs(x-MID)<half;};
const RING=9.4,rim=new Map(),ring=(x,y)=>{const key=x*1000+y;if(!rim.has(key))rim.set(key,drop(x,y)?distance(drop,x,y,12):0);return rim.get(key);};
const flare=(along,length,from,to)=>from+(to-from)*Math.pow(along/length,2.2);
const onArm=(x,y)=>{const d=Math.abs(x-MID);return d<=33&&Math.abs(y-ARM+.5)<flare(d,33,5.6,9);},onShaft=(x,y)=>y>=ARM-4&&y<=FOOT&&Math.abs(x-MID)<flare(Math.max(0,y-ARM),FOOT-ARM,5.6,9.5);
const CHIPS=[[78,44,3],[9,61,2.6],[61,9,2.4],[34,83,2.2],[27,34,1.8]];
const solid=(x,y)=>!CHIPS.some(([cx,cy,r])=>Math.hypot(x-cx,y-cy)<r)&&(onArm(x,y)||onShaft(x,y)||drop(x,y)&&ring(x,y)<=RING);
for(let y=0;y<=FOOT;y++)for(let x=8;x<80;x++){if(!solid(x,y))continue;const d=distance(solid,x,y,6);
 // Which way the surface faces, from how the edge distance changes
 const gx=distance(solid,x+1,y,6)-distance(solid,x-1,y,6),gy=distance(solid,x,y+1,6)-distance(solid,x,y-1,6),n=Math.hypot(gx,gy)||1,light=(gx*.5+gy*.85)/n;
 const grain=(Math.sin(x*.7+y*.45)+Math.sin(x*.33-y*.9)+Math.sin(x*1.9+y*1.3)*.5)*.16;
 let k;if(d<2.3)k=light>.55?(d<1.5?'H':'Y'):light>.05?(d<1.5?'Y':'G'):light>-.5?'G':'g';else if(d<3.2)k='5';else k=light*.3+grain>.22?'2':grain+light*.3>-.12?'3':'4';
 ankh.px(x,y,k);}
// Inlay: light running through the middle of the stone, broken where the stone has cracked
const lit=(x,y,n)=>{if(n%17<15)ankh.px(x,y,n%6<2?'T':'C');};
for(let y=4;y<44;y++)for(let x=20;x<68;x++){const d=ring(x,y);if(d>=4&&d<5.4&&solid(x,y))lit(x,y,Math.round(Math.atan2(y-24,x-MID)*22)+80);}
for(let y=ARM+9;y<FOOT-3;y++){lit(43,y,y);lit(44,y,y);}
for(let i=10;i<29;i++)for(const s of [-1,1])for(const j of [-1,0])lit(Math.round(MID+s*i-.5),ARM+j,i);
for(const [x,y,steps] of [[55,45,7],[39,74,8],[27,20,6],[66,56,5],[47,88,7]])for(let n=0,X=x;n<steps;n++){X+=((n*7+x)%3)-1;ankh.px(X,y+n,'5');}
// Seat of the light, where everything meets
for(let y=-7;y<=7;y++)for(let x=-7;x<=7;x++){const d=Math.hypot(x+.0,y+.0);if(d<7.2)ankh.px(44+x,ARM-1+y,d>5.4?(x+y<-1?'H':x+y<4?'G':'g'):d>4.2?'b':d>3?'B':d>1.8?'t':d>.8?'C':'w');}
for(const [x,y] of [[-1,-1],[0,-1],[-1,0]])ankh.px(44+x,ARM-1+y,'T');
// Dais: two courses of worn blocks, with signs still glowing between them
for(const [x0,x1,y0,h,block] of [[20,68,99,7,12],[7,81,106,10,15]])for(let x=x0;x<x1;x++){const n=Math.floor((x-x0+(h>8?4:0))/block),part=(x-x0+(h>8?4:0))%block,worn=((x*7)%13===0||part<1||x<x0+2||x>x1-3?1:0)+(x===x0||x===x1-1?1:0);
 for(let y=y0+worn;y<y0+h;y++){const d=y-y0-worn,grain=Math.sin(x*.8+y*1.1+n)*.5+Math.sin(x*.31-y*.7);ankh.px(x,y,part===0?'5':d===0?'1':d===1?'2':y===y0+h-1?'5':x<MID?(grain>.7?'2':grain>-.7?'3':'4'):(grain>.8?'3':grain>-.6?'4':'5'));}}
for(let x=26;x<63;x+=6){ankh.rect(x,102,3,1,'t');ankh.px(x+1,101,'C');ankh.px(x+1,103,'t');}
for(const [x,y,rx,ry] of [[5,111,7,5],[83,111,6,5],[15,113,6,3],[74,113,7,3]])boulder(ankh,x,y,rx,ry);
// Ivy: over the shoulder of the loop, along one arm, and around the foot
const leaf=(x,y,k)=>{ankh.rect(x,y,2,2,'9');ankh.px(x,y,k?'0':'9');ankh.px(x+1,y+1,'k');};
for(let i=0;i<30;i++){const x=59+i*.62,y=43+Math.sin(i*.42)*2.4;ankh.px(x,y,'k');if(i%3===0)leaf(Math.round(x),Math.round(y)-(i%2?2:-1),i%2);}
for(const [x,y,l,seed] of [[63,45,13,1],[70,44,21,2],[75,46,11,3],[58,20,12,2],[61,24,17,4],[23,104,9,2],[66,105,8,3]]){ivy(ankh,x,y,l,seed);}
for(let i=0;i<42;i++){const a=i*.21,x=MID+Math.sin(a)*9.5,y=98-i*.62;if(Math.cos(a)<-.15)continue;ankh.px(x,y,'k');ankh.px(x,y+1,'9');if(i%3===0)leaf(Math.round(x),Math.round(y)-2,i%2);}
grass(ankh,0,24,115,9,3);grass(ankh,24,64,115,4,5);grass(ankh,64,88,115,9,8);
ankh.outline('K');ankh.save(OUT+'ankh.png');
// --- Pedestal: a lotus of stone, open to the light it holds. 64x44 ---
const stand=new PixelCanvas(64,44);
// One petal from the heart outward: a curved leaf, wide in the middle, tipped with gold
function petal(cx,cy,reach,rise,width,[hi,mid,lo]){for(let s=0;s<=1;s+=.012){const x=cx+reach*Math.sin(s*1.45),y=cy-rise*Math.pow(s,1.25),w=width*Math.sin(Math.PI*Math.min(1,s*.8+.16));
 for(let j=-w;j<=w;j+=.5){const vx=reach===0?1:.75,vy=reach===0?0:.6*Math.sign(reach);const u=j/w*(reach>0?-1:1);stand.px(x+j*vx,y+j*vy,s>.9?(u<0?'Y':'G'):u>.55?lo:u<-.55||s>.82?hi:Math.abs(j)<.5&&s<.8?lo:mid);}}}
for(let y=8;y<30;y++)for(let x=16;x<48;x++){const d=Math.hypot((x-31.5)/15,(y-24)/13);if(d<1)stand.px(x,y,d<.35?'T':d<.62?'C':d+((x+y)%2)*.12<.9?'t':'c');}
for(const s of [-1,1])petal(31.5+s*2,32,s*13,25,5,['3','4','5']);petal(31.5,32,0,17,5.5,['3','4','5']);
for(const s of [-1,1])petal(31.5+s*3,34,s*28,19,5.5,['2','3','4']);
for(const s of [-1,1])petal(31.5+s*3,35,s*17,15,6,['1','2','4']);petal(31.5,36,0,14,6.5,['1','2','3']);
boulder(stand,31,38,13,6);boulder(stand,19,40,9,4);boulder(stand,45,40,10,4);
for(const x of [25,31,37]){stand.rect(x,36,2,2,'T');stand.px(x+1,37,'t');}
ivy(stand,13,35,6,1);ivy(stand,49,34,7,2);grass(stand,4,60,43,6,5);
stand.outline('K');stand.save(OUT+'weapon_stand.png');
// --- Weapons at rest, drawn as they float above their pedestals ---
const curved=new PixelCanvas(48,28);khopesh(curved,12,16,-12);curved.outline('K');curved.save(GAME+'/weapons/khopesh/stand.png');
const pair=new PixelCanvas(48,28);dagger(pair,18,22,-52);dagger(pair,29,22,-128);pair.outline('K');pair.save(GAME+'/weapons/daggers/stand.png');
const long=new PixelCanvas(48,28);spear(long,20,17,-10,19,47);long.outline('K');long.save(GAME+'/weapons/spear/stand.png');
// --- Blue lotus and papyrus beside the ankh. 64x84, with room at the sides to sway ---
const plant=new PixelCanvas(64,84),GREEN=['9','k'],PALE=['0','9'];
for(const [x0,x1,top,bend,size,tilt] of [[27,14,24,-3,12,-.35],[33,38,11,2,14,.1],[37,52,30,3,11,.4],[29,25,38,-1,9,-.15]]){plants.stem(plant,x0,82,x1,top,bend,GREEN);plants.umbel(plant,x1,top,size,tilt);}
for(const [x,length,lean] of [[24,34,-17],[28,46,-9],[36,42,12],[40,30,18],[31,26,-20],[34,24,16]])plants.blade(plant,x,82,length,lean);
for(const [x0,x1,top,bend] of [[30,31,41,3],[25,13,55,-3],[38,50,51,3],[33,41,66,1]])plants.stem(plant,x0,82,x1,top,bend,PALE);
plants.bud(plant,41,66,10,.25);plants.lotus(plant,13,56,14,-.22);plants.lotus(plant,50,52,15,.2);plants.lotus(plant,31,42,17,-.04);
boulder(plant,20,80,10,4);boulder(plant,42,79,12,5);grass(plant,5,59,83,12,4);
plant.outline('K');plant.save(OUT+'papyrus.png');
// --- The ankh players collect, 11x15 ---
const coin=new PixelCanvas(11,15,1,1);
coin.map(0,0,['..YYGG...','.YG..Gg..','.YG..Gg..','.YG..Gg..','..YGGg...','YYYTTGGGg','GGGtTGGgg','...YG....','...YG....','...YG....','...YG....','...YG....','..YYGg...']);
coin.outline('K');require('fs').mkdirSync(GAME+'/progress',{recursive:true});coin.save(GAME+'/progress/ankh.png');
// --- Shrine: a grotto in the rock, its light behind a bowl that a spring fills. 88x90 ---
const shrine=new PixelCanvas(88,90);
for(const [x,y,rx,ry] of [[44,30,27,27],[20,52,17,22],[68,51,17,23],[14,75,14,14],[74,75,14,14],[31,17,13,11],[58,16,14,11],[44,80,34,10]])boulder(shrine,x,y,rx,ry);
// The niche, arched, with a gold rim
for(let y=16;y<80;y++)for(let x=20;x<68;x++){const dx=x-43.5,d=y<38?Math.hypot(dx,(y-38)*1.02):Math.abs(dx);if(d>19)continue;
 const glow=Math.hypot(dx/17,(y-50)/30)+((x+y)%2)*.1;shrine.px(x,y,d>17.6?'5':d>15.4?(((y<38?Math.atan2(y-38,dx)*15:y)|0)%6===0?'B':dx<0||y<24?'Y':'G'):d>14.2?'g':glow<.34?'T':glow<.62?'C':glow<.98?'t':'c');}
// Winged sun carved over it
for(let i=0;i<17;i++){const y=13+Math.round(i*i*.022);for(const s of [-1,1]){const x=s<0?39-i:48+i;shrine.rect(x,y-2,1,2,'Y');shrine.rect(x,y,1,i<13?2:1,i%3===2?'g':'G');if(i<10)shrine.px(x,y+2,'B');}}
shrine.rect(41,8,6,10,'g');shrine.rect(39,10,10,6,'g');shrine.rect(41,9,6,8,'G');shrine.rect(40,10,8,6,'G');shrine.rect(41,10,4,3,'Y');shrine.rect(42,10,2,1,'H');
// Ankh above the bowl
shrine.map(39,33,['..YYYYY..','.YY...GG.','.YY...GG.','.YY...GG.','..YY.GG..','...YGG...','YYYYGGGGG','GGGGGGGgg','...YGg...','...YGg...','...YGg...','...YGg...','...YGg...']);
// Bowl, standing on a stone, and the basin its water runs into
boulder(shrine,43,68,9,10);shrine.rect(30,54,28,2,'Y');shrine.rect(31,56,26,2,'G');shrine.rect(33,58,22,2,'G');shrine.rect(36,60,16,1,'g');shrine.rect(32,53,24,1,'T');for(let x=33;x<55;x+=5)shrine.rect(x,56,2,2,'B');
shrine.rect(20,78,48,6,'t');shrine.rect(20,78,48,1,'T');for(let x=23;x<66;x+=9)shrine.rect(x,80,4,1,'C');
for(const [x,y,rx,ry] of [[17,82,9,7],[71,82,10,7],[31,87,11,4],[45,87,10,4],[58,87,10,4]])boulder(shrine,x,y,rx,ry);
bloom(shrine,29,79);bloom(shrine,60,79);
for(const [x,y,l,s] of [[21,14,20,1],[27,8,11,2],[64,9,16,3],[70,20,24,2],[10,38,20,3],[79,42,18,1],[15,34,12,2],[36,3,6,1],[53,4,6,2]]){ivy(shrine,x,y,l,s);shrine.rect(x-3,y-2,7,3,'9');shrine.rect(x-2,y-3,4,1,'0');}
grass(shrine,0,24,89,9,2);grass(shrine,66,88,89,9,6);
shrine.outline('K');shrine.save(OUT+'shrine.png');
// --- Portal: an arch of old blocks, overgrown. 88x104, its opening 44x80 at (22, 24) ---
const arch=new PixelCanvas(88,104),SPRING=46,HALF=21.5;
for(let y=0;y<104;y++)for(let x=0;x<88;x++){const dx=x-43.5,inArc=y<SPRING,r=inArc?Math.hypot(dx,y-SPRING):Math.abs(dx),d=r-HALF;if(d<0)continue;
 const along=inArc?Math.atan2(SPRING-y,dx)*27:dx>0?SPRING-y:85+y-SPRING,block=Math.floor(along/12.2),part=((along/12.2)%1+1)%1,wide=16+((block*37%5)+5)%5*.8+(inArc?0:(y-SPRING)*.04);if(d>wide)continue;
 const seam=part<.09,tone=((block*53%7)+7)%7,light=(dx<0?.25:-.2)+(inArc?(SPRING-y)/HALF*.35:0)+(d>wide-1.6?(dx<0||y<16?.5:-.5):0)+(Math.sin(x*.9+y*.5)+Math.sin(x*.4-y*.8))*.07-tone*.05;
 let k=light>.5?'1':light>.2?'2':light>-.2?'3':'4';if(seam)k='5';if(d<4.4)k=d<.9?'g':d<3.6?(part>.32&&part<.68?'B':dx<0||y<22?'Y':'G'):'5';arch.px(x,y,k);}
// Lotus as its keystone
arch.map(33,2,['..........Y..........','.....Y...YYY...Y.....','.....YY..YGY..YY.....','..Y..YGY.YGY.YGY..Y..','..YY..YGYYGYYGY..YY..','...YG..YGYGYGY..GY...','....YGG.GGYGG.GGY....','.....GGGGGBGGGGG.....','......gGGBTBGGg......','.......ggGBGgg.......']);
for(const [x,y,rx,ry] of [[10,96,11,9],[78,97,11,8],[4,101,6,4],[19,100,6,4],[69,101,6,4]])boulder(arch,x,y,rx,ry);
for(const [x,y,l,s] of [[12,24,26,1],[17,16,18,2],[7,34,30,3],[66,12,14,1],[72,20,30,2],[80,32,22,3],[27,8,9,2],[76,24,14,1],[60,7,7,3]]){ivy(arch,x,y,l,s);arch.rect(x-3,y-2,7,3,'9');arch.rect(x-2,y-3,4,1,'0');}
grass(arch,0,21,103,9,1);grass(arch,67,88,103,9,4);bloom(arch,75,99);
arch.outline('K');for(let y=0;y<104;y++)for(let x=22;x<66;x++){const dx=x-43.5;if((y<SPRING?Math.hypot(dx,y-SPRING):Math.abs(dx))<HALF)arch.a[y][x]=null;}
arch.save(OUT+'portal_arch.png');
// Its spiral, 12 frames of 44x80, cut to the shape of the opening
const TURNS=12,spiral=new PixelCanvas(44*TURNS,80);
for(let f=0;f<TURNS;f++)for(let y=0;y<80;y++)for(let x=0;x<44;x++){const dx=x-21.5,oy=y+24;if((oy<SPRING?Math.hypot(dx,oy-SPRING):Math.abs(dx))>=HALF+.5)continue;
 const px=dx/22,py=(y-42)/39,r=Math.hypot(px,py),dither=((x+y)%2)*.12,glow=Math.cos(2*Math.atan2(py,px)+7*Math.pow(r,.65)+f/TURNS*Math.PI*2)+dither*1.6-(r-.55)*.7;
 spiral.px(f*44+x,y,r+dither*.4<.15?'w':glow>1.12?'w':glow>.62?'T':glow>.2?'C':glow>-.35?'t':'c');}
spiral.save(OUT+'portal_spiral.png');
// --- Air dash medallion: a wing swept back by the wind ---
const dash=new PixelCanvas(20,20);
for(let y=0;y<20;y++)for(let x=0;x<20;x++){const d=Math.hypot(x-9.5,y-9.5);if(d<9.9)dash.px(x,y,d>8.9?'K':d>7.9?(x+y<17?'Y':'G'):'b');}
dash.map(4,5,['.......HH...','.TTTTTHHHH..','........HHH.','..CCCCCHHHHH','........HHH.','.TTTTTHHHH..','.......HH...','............','...CCCC.....']);
require('fs').mkdirSync(GAME+'/progress/unlocks',{recursive:true});dash.save(GAME+'/progress/unlocks/air_dash.png');
