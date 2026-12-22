// Carved signs and bricks shared by the regions' art scripts.
let seed=5;const rnd=n=>{seed=(Math.imul(seed,1103515245)+12345)&0x7fffffff;return (seed>>8)%n;};
const GLYPHS={
 ankh:['.###.','#...#','#...#','.###.','#####','..#..','..#..','..#..','..#..'],
 eye:['..#######..','.#..###..#.','#...###...#','.#..###..#.','..#######..','...#..##...','..#....###.'],
 water:['#...#...#.','.#.#.#.#.#','..#...#...','..........','#...#...#.','.#.#.#.#.#','..#...#...'],
 feather:['..##.','.####','.####','.####','.###.','.###.','..#..','..#..','..#..'],
 sun:['..###..','.#...#.','#..#..#','#.###.#','#..#..#','.#...#.','..###..'],
 bird:['.##......','####.....','.###.....','.#####...','.######..','..######.','...##..##','...#.....','..###....'],
 jackal:['#.#.........','###.........','####........','.##......##.','.#########.#','.########..#','.##....##..#','####..####..'],
 snake:['.##.......','####......','.##...##..','.#####.###','..##...##.']};
// Carved glyph: a dark cut with a lit lower edge
function carve(c,name,x,y,cut='5',lit='2'){const g=GLYPHS[name];for(const [d,k] of [[1,lit],[0,cut]])g.forEach((r,j)=>[...r].forEach((v,i)=>{if(v==='#')c.px(x+i+d,y+j+d,k);}));}
const NAMES=['ankh','eye','feather','jackal','water','sun','bird','snake'];
function glyphRow(c,x0,x1,y,h,first=0){let x=x0;for(let n=first;;n++){const g=NAMES[n%NAMES.length],w=GLYPHS[g][0].length;if(x+w+1>x1)break;carve(c,g,x,y+Math.floor((h-GLYPHS[g].length)/2));x+=w+4;}}
// Staggered bricks. Tiles when w is a multiple of bw and h of 2*bh.
function bricks(c,x0,y0,w,h,bw,bh,[hi,mid,lo,gap],detail=true){
 for(let r=0;r*bh<h;r++)for(let b=-1;b*bw<w;b++){const bx=b*bw+(r%2?bw/2:0),by=r*bh,chip=rnd(5),tone=rnd(6)===0?lo:mid;
  for(let j=0;j<bh&&by+j<h;j++)for(let i=0;i<bw;i++){const X=((bx+i)%w+w)%w;if(b===-1&&bx+i<0&&w%bw===0)continue;if(bx+i<0||bx+i>=w&&w%bw!==0)continue;
   let k=tone;if(i===bw-1||j===bh-1)k=gap;else if(j===0)k=hi;else if(i===bw-2||j===bh-2)k=lo;c.px(x0+X,y0+by+j,k);}
  if(detail){for(let n=0;n<2;n++)c.rect(x0+((bx+2+rnd(bw-5))%w+w)%w,y0+by+2+rnd(Math.max(1,bh-5)),1+rnd(2),1,rnd(2)?lo:hi);
   if(chip===0)for(let n=0,X=bx+3+rnd(bw-6);n<bh-3;n++){X+=rnd(3)-1;if(X>bx&&X<bx+bw-2&&by+1+n<h)c.px(x0+(X%w+w)%w,y0+by+1+n,gap);}}}
}
module.exports={rnd,GLYPHS,carve,glyphRow,bricks};
