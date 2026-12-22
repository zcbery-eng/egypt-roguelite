// Draws the pause menu: its carved frame and the parts of its rows.
// Usage: node pause_menu.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const OUT=process.argv[2]+'/ui/pause_menu/';
require('fs').mkdirSync(OUT,{recursive:true});
// --- Frame, 264x206: a temple gate. The rows go between its columns ---
const W=264,H=206,c=new PixelCanvas(W,H),mid=W/2;
c.rect(14,24,W-28,H-36,'8');
// Faint blocks behind the rows
for(let y=36;y<H-14;y+=18){c.rect(28,y,W-56,1,'a');for(let x=40+(y/18&1)*22;x<W-30;x+=44)c.rect(x,y,1,18,'a');}
// Columns wound with lapis and gold
for(const x of [12,W-28]){c.rect(x,30,16,H-42,'3');c.rect(x,30,2,H-42,'1');c.rect(x+2,30,3,H-42,'2');c.rect(x+12,30,4,H-42,'5');
 for(const y of [44,H-34]){c.rect(x,y,16,12,'G');c.rect(x,y,16,1,'Y');c.rect(x,y+11,16,1,'g');for(let i=1;i<16;i+=5)c.rect(x+i,y+3,3,6,'B');}
 // Carved signs down the shaft: ankh, eye, water, reed
 [['.GGG.','.G.G.','.GGG.','GGGGG','..G..','..G..','..G..'],['.....','.GGG.','G.G.G','.GGG.','..G..','..GG.','.....'],['.G..G','G.GG.','.....','.G..G','G.GG.','.....','.....'],['..GG.','.GGG.','.GG..','.G...','.G...','.G...','GGG..'],['.GGG.','GGGGG','GGGGG','.GGG.','.....','GGGGG','.....'],['.GGG.','.G.G.','.GGG.','GGGGG','..G..','..G..','..G..']]
  .forEach((r,i)=>{c.map(x+6,65+i*17,r.map(q=>q.replace(/G/g,'5')));c.map(x+5,64+i*17,r.map(q=>q.replace(/G/g,'G')));});}
// Curved cornice, wider at the top
for(let y=0;y<16;y++){const out=y<3?0:Math.round(Math.min(10,Math.sqrt(y-2)*2.8));
 c.rect(out+1,14+y,W-2-out*2,1,y<1?'Y':y<3?'G':y>13?(y>14?'g':'G'):'4');
 if(y>2&&y<14)for(let x=out+3;x<W-out-4;x+=6)c.rect(x,14+y,3,1,y<7?'3':'5');}
// Winged sun over the gate
for(const s of [-1,1])for(let i=0;i<46;i++){const top=11+Math.round(i*i/260),len=Math.round(13-i*.2-(i%5===4?2:0));
 for(let j=0;j<len;j++)c.px(s<0?mid-9-i:mid+8+i,top+j,j<1?'Y':j<4?'G':j<5?'K':j<9?(i%5===4?'K':j<7?'T':'t'):(i%5===4?'K':j===len-1?'Y':'B'));}
for(let y=0;y<24;y++)for(let x=0;x<24;x++){const d=Math.hypot(x-11.5,y-11.5);if(d<11)c.px(mid-12+x,3+y,d>10?'K':d>8.6?'Y':d>7.6?'g':d>6.6?'r':x+y<19?'P':'R');}
c.rect(mid-4,8,3,2,'F');
// Step at the foot
c.rect(5,H-14,W-10,12,'4');c.rect(5,H-14,W-10,1,'1');c.rect(5,H-13,W-10,2,'2');c.rect(5,H-4,W-10,2,'5');
for(let x=11;x<W-11;x+=6){c.rect(x,H-9,3,3,'B');c.px(x,H-9,'C');}
c.outline('K');c.save(OUT+'frame.png');
// --- Parts used by the theme, saved at screen size: Godot does not scale them ---
const big={scale:3};
// Selected row: a gold-edged band with a pointed end each side
const row=new PixelCanvas(24,22);row.rect(4,2,16,18,'b');row.rect(4,2,16,1,'G');row.rect(4,19,16,1,'g');
for(let i=0;i<4;i++)for(const s of [0,1])row.rect(s?20+i:3-i,5+i*2,1,12-i*4,i>1?'T':'G');
row.save(OUT+'selected.png',big);
const groove=new PixelCanvas(7,5);groove.rect(0,0,7,5,'K');groove.rect(1,1,5,3,'f');groove.rect(1,1,5,1,'g');groove.save(OUT+'groove.png',big);
const filled=new PixelCanvas(7,5);filled.rect(0,0,7,5,'K');filled.rect(1,1,5,3,'G');filled.rect(1,1,5,1,'Y');filled.save(OUT+'filled.png',big);
// Slider handle: a small sun
const sun=new PixelCanvas(11,11);for(let y=0;y<11;y++)for(let x=0;x<11;x++){const d=Math.hypot(x-5,y-5);if(d<5.4)sun.px(x,y,d>4.4?'K':d>3.2?'Y':x+y<9?'F':'P');}
sun.save(OUT+'sun.png',big);
// Leave button on the card screen
for(const [name,edge,fill] of [['button','g','8'],['button_hover','Y','7']]){const b=new PixelCanvas(15,15);b.rect(0,0,15,15,'K');b.rect(1,1,13,13,edge);b.rect(2,2,11,11,'K');b.rect(3,3,9,9,fill);
 for(const [x,y] of [[1,1],[12,1],[1,12],[12,12]])b.rect(x,y,2,2,name==='button'?'t':'T');b.save(OUT+name+'.png',big);}
