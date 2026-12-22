// Turns pixel letters into a TrueType font. One art pixel is a tenth of the
// font size, so size 30 gives 3 screen pixels, the same as the sprites.
const fs=require('fs');
const UNIT=100,EM=1000;
// Outlines of the filled pixels, clockwise, holes the other way
function trace(rows,ascent){
 const on=(x,y)=>rows[y]!==undefined&&rows[y][x]==='#',from=new Map();
 const add=(a,b)=>{const k=a.join();from.has(k)?from.get(k).push(b):from.set(k,[b]);};
 rows.forEach((r,y)=>[...r].forEach((_,x)=>{if(!on(x,y))return;
  if(!on(x,y-1))add([x,y],[x+1,y]);if(!on(x+1,y))add([x+1,y],[x+1,y+1]);
  if(!on(x,y+1))add([x+1,y+1],[x,y+1]);if(!on(x-1,y))add([x,y+1],[x,y]);}));
 const contours=[];
 while(from.size){const start=from.keys().next().value;let at=start.split(',').map(Number),dir=null;const pts=[];
  do{const k=at.join(),outs=from.get(k);
   // Where two shapes touch at a corner, turn right to keep them apart
   let i=0;if(outs.length>1&&dir)i=Math.max(0,outs.findIndex(o=>o[0]-at[0]===-dir[1]&&o[1]-at[1]===dir[0]));
   const next=outs.splice(i,1)[0];if(!outs.length)from.delete(k);
   const d=[next[0]-at[0],next[1]-at[1]];if(!dir||d[0]!==dir[0]||d[1]!==dir[1])pts.push(at);dir=d;at=next;
  }while(at.join()!==start);
  contours.push(pts.map(([x,y])=>[x*UNIT,(ascent-y)*UNIT]));}
 return contours;}
const u16=(...v)=>{const b=Buffer.alloc(v.length*2);v.forEach((n,i)=>b.writeUInt16BE(n&0xffff,i*2));return b;};
const u32=(...v)=>{const b=Buffer.alloc(v.length*4);v.forEach((n,i)=>b.writeUInt32BE(n>>>0,i*4));return b;};
// letters: {character: rows of '#' and '.'}, top row at the ascent line.
function writeFont(file,name,letters,{ascent,above=1,descent=2,space=3}){
 const chars=Object.keys(letters).concat(' ').sort((a,b)=>a.codePointAt(0)-b.codePointAt(0));
 const glyphs=[{rows:['###','#.#','#.#','#.#','###'],w:3},...chars.map(c=>c===' '?{rows:[],w:space-1}:{rows:letters[c],w:letters[c][0].length})];
 let maxPts=0,maxCont=0;const loca=[0],data=[],box=[0,0,0,0];
 for(const g of glyphs){const cs=trace(g.rows,ascent);let b=Buffer.alloc(0);
  if(cs.length){const p=cs.flat(),xs=p.map(q=>q[0]),ys=p.map(q=>q[1]);g.box=[Math.min(...xs),Math.min(...ys),Math.max(...xs),Math.max(...ys)];
   box[0]=Math.min(box[0],g.box[0]);box[1]=Math.min(box[1],g.box[1]);box[2]=Math.max(box[2],g.box[2]);box[3]=Math.max(box[3],g.box[3]);
   let n=-1;const delta=v=>u16(...v.map((q,i)=>q-(i?v[i-1]:0)));
   b=Buffer.concat([u16(cs.length,...g.box),u16(...cs.map(c=>n+=c.length)),u16(0),Buffer.alloc(p.length,1),delta(xs),delta(ys)]);
   if(b.length%4)b=Buffer.concat([b,Buffer.alloc(4-b.length%4)]);maxPts=Math.max(maxPts,p.length);maxCont=Math.max(maxCont,cs.length);}
  data.push(b);loca.push(loca.at(-1)+b.length);}
 const advance=glyphs.map(g=>(g.w+1)*UNIT),top=(ascent+above)*UNIT,low=descent*UNIT,codes=chars.map(c=>c.codePointAt(0));
 // One character map segment per character, then the closing one
 const n=codes.length+1,pow=2**Math.floor(Math.log2(n));
 const map=u16(4,16+n*8,0,n*2,pow*2,Math.log2(pow),(n-pow)*2,...codes,0xffff,0,...codes,0xffff,...codes.map((c,i)=>i+1-c),1,...Array(n).fill(0));
 const names=[[1,name],[2,'Regular'],[3,name],[4,name],[6,name.replace(/ /g,'')]].map(([id,t])=>[id,Buffer.from(t,'utf16le').swap16()]);let off=0;
 const T={
  'OS/2':Buffer.concat([u16(4,500,400,5,0,650,600,0,75,650,600,0,350,50,250,0),Buffer.alloc(10),u32(1,0,0,0),Buffer.from('GAME'),u16(0x40,codes[0],codes.at(-1),top,-low,0,top,low),u32(1,0),u16(500,ascent*UNIT,0,32,1)]),
  cmap:Buffer.concat([u16(0,1,3,1),u32(12),map]),glyf:Buffer.concat(data),
  head:Buffer.concat([u32(0x10000,0x10000,0,0x5f0f3cf5),u16(3,EM),u32(0,0,0,0),u16(...box,0,8,2,1,0)]),
  hhea:Buffer.concat([u32(0x10000),u16(top,-low,0,Math.max(...advance),0,0,box[2],1,0,0,0,0,0,0,0,glyphs.length)]),
  hmtx:Buffer.concat(glyphs.map((g,i)=>u16(advance[i],g.box?g.box[0]:0))),loca:u32(...loca),
  maxp:Buffer.concat([u32(0x10000),u16(glyphs.length,maxPts,maxCont,0,0,1,0,0,0,0,0,0,0,0)]),
  name:Buffer.concat([u16(0,names.length,6+12*names.length),...names.map(([id,b])=>{const r=u16(3,1,0x409,id,b.length,off);off+=b.length;return r;}),...names.map(q=>q[1])]),
  post:Buffer.concat([u32(0x30000,0),u16(-100,50),u32(0,0,0,0,0)])};
 const pad=b=>b.length%4?Buffer.concat([b,Buffer.alloc(4-b.length%4)]):b,sum=b=>{let s=0;b=pad(b);for(let i=0;i<b.length;i+=4)s=(s+b.readUInt32BE(i))>>>0;return s;};
 const tags=Object.keys(T).sort(),p2=2**Math.floor(Math.log2(tags.length));let at=12+16*tags.length;
 const dir=[u32(0x10000),u16(tags.length,p2*16,Math.log2(p2),(tags.length-p2)*16)];
 let headAt;for(const t of tags){if(t==='head')headAt=at;dir.push(Buffer.from(t),u32(sum(T[t]),at,T[t].length));at+=pad(T[t]).length;}
 const out=Buffer.concat([...dir,...tags.map(t=>pad(T[t]))]);out.writeUInt32BE((0xb1b0afba-sum(out))>>>0,headAt+8);
 fs.writeFileSync(file,out);}
module.exports={writeFont};
