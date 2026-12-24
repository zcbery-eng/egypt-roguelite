// Draws the winged sun that opens above announcements: the sun, and its right
// wing, which the game mirrors for the left side. Also the light that carries a
// blessing to the door.
// Usage: node notice.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const OUT=process.argv[2]+'/ui/notice/';
require('fs').mkdirSync(OUT,{recursive:true});
// --- Sun between two cobras, 31x21 ---
const sun=new PixelCanvas(31,21);
for(const s of [-1,1]){const X=x=>15+s*x;[[8,15],[9,16],[10,16],[11,15],[12,14],[12,13],[12,12],[11,11],[11,10],[12,9],[12,8]].forEach(([x,y],i)=>{sun.px(X(x),y,i%2?'G':'Y');sun.px(X(x),y+1,'g');});sun.px(X(13),8,'Y');sun.px(X(13),9,'P');sun.px(X(11),7,'T');sun.px(X(12),7,'G');}
for(let y=-8;y<=8;y++)for(let x=-8;x<=8;x++){const d=Math.hypot(x,y),light=-x*.5-y*.85;if(d<8.3)sun.px(15+x,10+y,d>6.8?(light>2?'H':light>-3?'Y':'G'):d>5.7?'g':d>4.6?'t':Math.hypot(x+1.5,y+1.5)<2?'w':light>-1.5?'H':'Y');}
sun.outline('K');sun.save(OUT+'sun.png');
// --- Wing, 78x18, its root on the left: three rows of feathers, each shorter than the one above ---
const wing=new PixelCanvas(78,18);
const top=x=>2+Math.pow(x/76,2)*4;
const row=(length,from,height,width,[light,mid,dark])=>{for(let x=0;x<length;x++){const y0=Math.round(top(x))+from,n=Math.floor(x/width),part=x%width,left=1-x/length,h=Math.max(1,Math.round(height*Math.min(1,left*2.2+.25))-(part===width-1?1:0));
 for(let j=0;j<h;j++)wing.px(x,y0+j,part===width-1?dark:j===0?light:j===h-1&&n%2?dark:mid);}};
row(48,8,7,4,['G','g','5']);row(62,4,5,4,['C','t','c']);row(75,1,4,5,['B','B','b']);
for(let x=0;x<77;x++){const y=Math.round(top(x));wing.px(x,y,x%12<2?'H':'Y');wing.px(x,y+1,'G');}
wing.outline('K');wing.save(OUT+'wing.png');
// --- Both at dusk, for when the player falls ---
const dusk={H:'F',Y:'P',G:'R',g:'r',w:'H',T:'P',t:'r',C:'R',c:'r',B:'r',b:'5',5:'5',P:'F'};
for(const [c,name] of [[sun,'sun'],[wing,'wing']]){c.a=c.a.map(row=>row.map(k=>k&&(dusk[k]||k)));c.save(OUT+name+'_fallen.png');}
// --- The light that carries a blessing to the door, 11x11 ---
const star=new PixelCanvas(11,11);
for(let y=-5;y<=5;y++)for(let x=-5;x<=5;x++){const d=Math.abs(x)+Math.abs(y),arm=x===0||y===0;if(d<2)star.px(5+x,5+y,'w');else if(d<3)star.px(5+x,5+y,'H');else if(arm)star.px(5+x,5+y,d<5?'Y':'G');}
star.save(process.argv[2]+'/blessings/blessing_star.png');
