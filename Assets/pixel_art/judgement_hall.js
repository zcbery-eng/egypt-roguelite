// Draws the Hall of Judgement: black marble, gold and the great scales.
// Usage: node judgement_hall.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const {rnd,GLYPHS,carve,bricks}=require('./stonework.js');
const OUT=process.argv[2]+'/levels/judgement/art/';require('fs').mkdirSync(OUT,{recursive:true});
const save=(c,f)=>c.save(OUT+f+'.png');
const MARBLE=['#','$','%','+'];
// Pale veins wandering through the marble
function veins(c,w,y0,y1,count){for(let n=0;n<count;n++){let x=rnd(w),y=y0+rnd(y1-y0);for(let i=0;i<5+rnd(9);i++){c.px((x+w)%w,y,rnd(3)?'#':'@');x+=1+rnd(2);y+=rnd(3)-1;if(y>=y1||y<y0)break;}}}
// --- Floor, 128x40, a gold line and a row of carved signs under its edge ---
const floor=new PixelCanvas(128,40);bricks(floor,0,18,128,22,64,11,MARBLE);
floor.rect(0,0,128,1,'H');floor.rect(0,1,128,2,'G');floor.rect(0,3,128,1,'g');floor.rect(0,4,128,13,'$');floor.rect(0,17,128,1,'g');veins(floor,128,5,16,5);
['ankh','feather','eye','jackal','sun','feather','bird','ankh'].forEach((g,i)=>carve(floor,g,i*16+8-(GLYPHS[g][0].length>>1),6,'g','%'));save(floor,'floor');
const wall=new PixelCanvas(32,96);bricks(wall,0,0,32,96,32,24,MARBLE);veins(wall,29,0,96,5);wall.rect(29,0,1,96,'g');wall.rect(30,0,1,96,'G');wall.rect(31,0,1,96,'z');save(wall,'wall');
const ceiling=new PixelCanvas(128,32);bricks(ceiling,0,0,128,26,64,13,MARBLE);ceiling.rect(0,26,128,1,'g');ceiling.rect(0,27,128,4,'$');for(let x=2;x<128;x+=8)ceiling.rect(x,27,4,4,x%16===2?'b':'g');ceiling.rect(0,31,128,1,'z');save(ceiling,'ceiling');
// --- Far wall: great dark slabs ---
const back=new PixelCanvas(160,144);bricks(back,0,0,160,144,80,36,['&','*','*','+'],false);for(let n=0;n<40;n++)back.rect(rnd(157),rnd(144),1+rnd(3),1,rnd(2)?'&':'+');save(back,'back_wall');
// --- Column, 44x282, square and plain with thin gold bands ---
const col=new PixelCanvas(44,282);col.rect(8,14,28,256,'=');col.rect(8,14,3,256,'-');col.rect(33,14,3,256,'+');for(const x of [15,22,29])col.rect(x,30,1,230,'*');
col.rect(2,0,40,8,'-');col.rect(2,7,40,1,'4');col.rect(5,8,34,6,'=');for(const y of [22,26,140,144,258])col.rect(8,y,28,1,'4');
['eye','ankh','feather','jackal','sun','ankh'].forEach((g,i)=>carve(col,g,22-(GLYPHS[g][0].length>>1),36+i*17,'4','+'));
col.rect(5,270,34,5,'-');col.rect(5,274,34,1,'4');col.rect(1,275,42,7,'=');save(col,'column');
// --- The great scales, 230x190: a heart against the feather of truth ---
const s=new PixelCanvas(230,190),c=115,line=(x0,y0,x1,y1,k)=>{const n=Math.max(Math.abs(x1-x0),Math.abs(y1-y0));for(let i=0;i<=n;i++)s.px(x0+(x1-x0)*i/n,y0+(y1-y0)*i/n,k);};
for(let y=26;y<176;y++){const h=y>150?3+(y-150)/3:3;for(let x=-Math.round(h);x<=h;x++)s.px(c+x,y,x<-h/2?'3':x>h/2?'5':'4');}
s.rect(c-24,176,48,5,'4');s.rect(c-24,176,48,1,'3');s.rect(c-32,181,64,9,'5');s.rect(c-32,181,64,1,'4');for(const y of [60,64,120,124])s.rect(c-3,y,7,2,'z');
for(let x=-92;x<=92;x++){const y=36+Math.round(x*x/1400);s.rect(c+x,y,1,4,'4');s.px(c+x,y,'3');if(x%12===0)s.rect(c+x,y+1,1,2,'z');}
s.rect(c-6,30,13,14,'4');s.rect(c-6,30,13,1,'3');s.rect(c-2,34,5,5,'z');
const jackal=['.#.....#.....','.##...##.....','.##...##.....','.#######.....','.########....','.##.######...','.###########.','.############','.######......','######.......','#####........'];
jackal.forEach((r,j)=>[...r].forEach((v,i)=>{if(v==='#')s.rect(c-13+i*2,4+j*2,2,2,(i+j)%5?'5':'4');}));s.rect(c-7,14,2,2,'t');
for(const d of [-1,1]){const px=c+d*90,py=122;line(px,42,px-24,py,'5');line(px,42,px+24,py,'5');line(px,42,px,py,'5');for(let i=-28;i<=28;i++){const h=Math.round(7*Math.sqrt(1-(i/28.5)**2));s.rect(px+i,py,1,h+1,'4');s.px(px+i,py,'3');s.px(px+i,py+h,'5');}}
const heart=['..###..###..','.##########.','############','############','.##########.','..########..','...######...','....####....','.....##.....'];heart.forEach((r,j)=>[...r].forEach((v,i)=>{if(v==='#')s.rect(c-102+i*2,103+j*2,2,2,i<3?'q':'r');}));
for(let i=0;i<44;i++){const t=i/44,w=Math.round(8*Math.sin(Math.PI*Math.min(1,.12+t*.85)));const x=c+90+Math.round(Math.sin(t*2)*5)-3;for(let j=-w;j<=w;j++)s.px(x+j,78+i,Math.abs(j)<1?'5':(j+i)%4===0?'l':'3');}
save(s,'great_scales');
// --- Seated jackal on a plinth, 72x96, looking right ---
const j=new PixelCanvas(72,96);j.rect(4,72,64,24,'=');j.rect(4,72,64,1,'-');j.rect(4,76,64,1,'4');j.rect(4,91,64,1,'4');['eye','feather','ankh'].forEach((g,i)=>carve(j,g,12+i*19,79,'4','+'));
j.limb(14,69,48,66,10,14,['-','=','+'],false);j.limb(48,68,52,34,14,9,['-','=','+'],false);j.rect(46,66,22,6,'=');j.rect(46,66,22,1,'-');j.limb(14,66,6,72,4,3,['-','=','+'],false);
j.limb(50,30,66,34,11,4,['-','=','+'],false);j.limb(47,28,46,10,5,2,['-','=','+'],false);j.limb(54,28,54,11,5,2,['-','=','+'],false);j.rect(55,27,2,2,'t');for(let i=0;i<4;i++)j.rect(46,38+i*2,12,1,i%2?'b':'4');save(j,'jackal_statue');
