// Small pixel-art canvas with the game's shared palette and a PNG writer.
const fs=require('fs'),zlib=require('zlib');
const PALETTE={
 K:'1a1210',                                  // outline
 H:'f7dca0',Y:'f6d67c',G:'d9a441',g:'8f6426', // gold, light to dark
 Z:'b5803f',z:'6d4621',                       // bronze
 B:'2f57a0',b:'182e5c',                       // lapis
 T:'5ff2e2',t:'1f8f8a',                       // turquoise, spirit light
 R:'a82a38',r:'64161f',                       // red cloth
 S:'eadfbd',s:'a8966f',                       // bone
 W:'dcc79a',L:'b39a6e',l:'77613f',            // linen
 N:'a0623c',n:'74422a',m:'4a291b',           // skin
 E:'8a82a3',D:'5a5369',d:'322d3d',           // jackal mask
 C:'35b5ad',c:'17595c',                      // turquoise cloth, with t between
 1:'cfaa70',2:'a07c4e',3:'7d5f3c',4:'5f472e',5:'422f1e', // sandstone you can stand on
 6:'443425',7:'33271c',8:'241b14',            // heavy structure
 a:'221b17',e:'1c1613',f:'16110f',            // far wall
 h:'3a2e23',i:'2b221a',j:'1f1814',            // columns
 u:'3d2c1d',v:'1d3436',q:'3c201c',            // faded wall paintings
 F:'ff9a3c',P:'e8483c',                       // flame, danger
 A:'a3b8a2',I:'6f9187',J:'4a6c69',M:'2f4a4c',            // wet stone you can stand on
 O:'2a4346',Q:'1f3336',U:'172629',V:'0e181b',            // temple structure
 X:'14242b',x:'111d23',y:'0c161b',                       // temple far wall
 o:'20393e',p:'192c31',                                  // temple columns
 0:'8f9a4a',9:'5f6b32',k:'39431f',                        // crocodile hide
 '@':'6f6880','#':'484257','$':'312d3e','%':'211e2b',      // black marble
 '&':'1b1824','*':'15121c','+':'0f0d15','-':'2b2738','=':'201d2b', // judgement hall: far wall, columns
 '!':'0f1228','?':'171a38','~':'252348','^':'3a2c52',':':'573752',';':'78444f','<':'9a5748','>':'b9764e', // oasis: dusk sky
 '|':'7a4a4c','(':'4f3546','[':'3e2b3d','/':'2b2030',     // oasis: dunes and pyramids
 ')':'5a86cc',']':'b4d4ee',                                // blue lotus, with B and b
 w:'ffffff'};
class PixelCanvas{
 // Drawing coordinates are shifted by (ox, oy). Nothing is drawn below `ground`.
 constructor(w,h,ox=0,oy=0,ground=Infinity){Object.assign(this,{w,h,ox,oy,ground});this.a=Array.from({length:h},()=>Array(w).fill(null));}
 px(x,y,k){y=Math.round(y);if(y>this.ground)return;x=Math.round(x)+this.ox;y+=this.oy;if(x>=0&&y>=0&&x<this.w&&y<this.h)this.a[y][x]=k;}
 rect(x,y,w,h,k){for(let j=0;j<h;j++)for(let i=0;i<w;i++)this.px(x+i,y+j,k);}
 // Rows of palette letters; '.' is empty. `shift(row)` slides rows sideways.
 map(x,y,rows,shift=()=>0){rows.forEach((r,j)=>[...r].forEach((k,i)=>{if(k!=='.')this.px(x+i+Math.round(shift(j)),y+j,k);}));}
 // Tapered limb, lit from the front and above. `wrapped` adds linen bands.
 limb(x0,y0,x1,y1,w0,w1,[hi,mid,lo],wrapped=true){const n=Math.max(1,Math.round(Math.max(Math.abs(y1-y0),Math.abs(x1-x0))));const steep=Math.abs(y1-y0)>=Math.abs(x1-x0);
  for(let i=0;i<=n;i++){const t=i/n,x=x0+(x1-x0)*t,y=y0+(y1-y0)*t,wd=Math.round(w0+(w1-w0)*t);
   for(let j=0;j<wd;j++){let k=steep?(j===wd-1?hi:j<wd/3?lo:mid):(j===0?hi:j>=wd-1?lo:mid);if(wrapped&&(i+(j>>1))%4===3)k=lo;
    steep?this.px(Math.round(x-wd/2)+j,y,k):this.px(x,Math.round(y-wd/2)+j,k);}}}
 outline(k){const add=[],{a,w,h}=this;for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(!a[y][x]&&[[1,0],[-1,0],[0,1],[0,-1]].some(([i,j])=>a[y+j]&&a[y+j][x+i]))add.push([x,y]);add.forEach(([x,y])=>a[y][x]=k);}
 stamp(other,x,y){other.a.forEach((r,j)=>r.forEach((k,i)=>{if(k)this.a[y+j][x+i]=k;}));}
 save(file,{scale=1,background=null}={}){const W=this.w*scale,H=this.h*scale,raw=Buffer.alloc(H*(W*4+1));
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){const k=this.a[y/scale|0][x/scale|0],o=y*(W*4+1)+1+x*4,hex=k?PALETTE[k]:background;if(hex){const v=parseInt(hex,16);raw[o]=v>>16;raw[o+1]=v>>8&255;raw[o+2]=v&255;raw[o+3]=255;}}
  const T=[...Array(256)].map((_,n)=>{for(let i=0;i<8;i++)n=n&1?0xedb88320^(n>>>1):n>>>1;return n>>>0;}),crc=b=>{let r=~0;for(const v of b)r=T[(r^v)&255]^(r>>>8);return ~r>>>0;};
  const ch=(t,d)=>{const b=Buffer.alloc(12+d.length);b.writeUInt32BE(d.length);b.write(t,4);d.copy(b,8);b.writeUInt32BE(crc(b.subarray(4,8+d.length)),8+d.length);return b;};
  const hd=Buffer.alloc(13);hd.writeUInt32BE(W,0);hd.writeUInt32BE(H,4);hd[8]=8;hd[9]=6;
  fs.writeFileSync(file,Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),ch('IHDR',hd),ch('IDAT',zlib.deflateSync(raw)),ch('IEND',Buffer.alloc(0))]));}
}
module.exports={PixelCanvas,PALETTE};
