// Draws the pixel-art samples. 1 art pixel = 3 screen pixels (640x360 base).
// Usage: node make_pixel.js <output folder>
const fs=require('fs'),zlib=require('zlib'),out=process.argv[2];
const C={K:'1a1210',G:'d9a441',g:'8f6426',Y:'f6d67c',B:'2f57a0',b:'182e5c',W:'dcc79a',L:'b39a6e',l:'77613f',S:'eadfbd',s:'a8966f',T:'5ff2e2',t:'1f8f8a',R:'a82a38',r:'64161f',Z:'b5803f',z:'6d4621',H:'f7dca0',
 1:'8a6a42',2:'a98453',3:'6b5033',4:'c9a46c',5:'4a3623',6:'33251a'};
function canvas(w,h){const a=Array.from({length:h},()=>Array(w).fill(null));
 const c={w,h,a,px(x,y,k){x=Math.round(x);y=Math.round(y);if(x>=0&&y>=0&&x<w&&y<h)a[y][x]=k==='.'?a[y][x]:k;},
 map(x,y,rows){rows.forEach((r,j)=>[...r].forEach((k,i)=>{if(k!=='.')c.px(x+i,y+j,k);}));},
 rect(x,y,ww,hh,k){for(let j=0;j<hh;j++)for(let i=0;i<ww;i++)c.px(x+i,y+j,k);},
 // limb shaded from lit front (right) to shadowed back (left)
 limb(x0,y0,x1,y1,w0,w1,[hi,mid,lo],wrap){const n=Math.max(Math.abs(y1-y0),Math.abs(x1-x0));const steep=Math.abs(y1-y0)>=Math.abs(x1-x0);
  for(let i=0;i<=n;i++){const t=i/n,x=x0+(x1-x0)*t,y=y0+(y1-y0)*t,wd=Math.round(w0+(w1-w0)*t);
   for(let j=0;j<wd;j++){let k=j===wd-1?hi:j<wd/3?lo:mid;if(!steep)k=j===0?hi:j>=wd-1?lo:mid;if(wrap&&(i+(j>>1))%4===3)k=lo;
    steep?c.px(Math.round(x-wd/2)+j,y,k):c.px(x,Math.round(y-wd/2)+j,k);}}},
 outline(k){const add=[];for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(!a[y][x]&&[[1,0],[-1,0],[0,1],[0,-1]].some(([i,j])=>a[y+j]&&a[y+j][x+i]))add.push([x,y]);add.forEach(([x,y])=>a[y][x]=k);},
 save(f){const raw=Buffer.alloc(h*(w*4+1));for(let y=0;y<h;y++)for(let x=0;x<w;x++){const k=a[y][x],o=y*(w*4+1)+1+x*4;if(k){const v=parseInt(C[k],16);raw[o]=v>>16;raw[o+1]=v>>8&255;raw[o+2]=v&255;raw[o+3]=255;}}
  const crcT=[...Array(256)].map((_,n)=>{for(let i=0;i<8;i++)n=n&1?0xedb88320^(n>>>1):n>>>1;return n>>>0;}),crc=b=>{let r=~0;for(const v of b)r=crcT[(r^v)&255]^(r>>>8);return ~r>>>0;};
  const ch=(t,d)=>{const b=Buffer.alloc(12+d.length);b.writeUInt32BE(d.length);b.write(t,4);d.copy(b,8);b.writeUInt32BE(crc(b.subarray(4,8+d.length)),8+d.length);return b;};
  const hd=Buffer.alloc(13);hd.writeUInt32BE(w,0);hd.writeUInt32BE(h,4);hd[8]=8;hd[9]=6;
  fs.writeFileSync(`${out}/${f}.png`,Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),ch('IHDR',hd),ch('IDAT',zlib.deflateSync(raw)),ch('IEND',Buffer.alloc(0))]));}};return c;}
// --- Warrior, 80x64, feet on the bottom row, body centered on x=36 ---
const w=canvas(80,64),linen=['W','L','l'],shade=['L','l','l'];
w.limb(30,32,26,40,4,4,shade,true);w.limb(26,40,28,47,4,3,shade,true);w.rect(26,47,4,3,'s');      // back arm
w.limb(33,48,30,55,6,5,shade,true);w.limb(30,55,28,61,4,4,shade,true);w.rect(26,61,7,2,'l');      // back leg
w.limb(40,48,43,55,6,5,linen,true);w.limb(43,55,42,61,5,4,linen,true);w.rect(40,60,8,2,'L');w.rect(43,60,5,1,'W'); // front leg
w.map(30,33,['.lLLLLLWWLW.','.lLLLLWWWWW.','.lKKLLKKWWW.','.llLLLLLLWW.','..lKLLKKWW..','..lLLLLLWW..','..llLLLLW...','..lLKLLWW...']); // ribs through wrappings
w.map(28,41,['.gGGGYYGGYYGg...','.gGYTTYGRRGGg...','.lLLWWWLRRRLW...','.lLLLWWWRRRWW...','.lLLWLWWRrRLWW..','lLLLWLWWRrRLWW..','lLLLWLWWRRRLWW..','lLLWWLWWRrRLWWW.','lLLWLLWLRrRLLWW.','lLLWLLWLRrRLLWW.','l.LW.LW.RRRL.WW.','l.L..L..RrR...W.','........r.R.....']); // kilt and sash
w.map(28,29,['..GYTYGYTYGYG...','.gGTGYTGYTGYTG..','.gGGTGGYTGGTGGg.','..gGGGTGGGTGGg..','....gGGGGGGg....']); // broad collar
w.map(28,14,['....gGGYYYG.....','...gBBGBBGBYG...','..gGGBGGBGGBGY..','..bBBGBBGBGGGG..','..gGGBGGBSSSSSS.','..bBBGBBGSSSSSS.','..gGGBGGsSKKSSK.','..bBBGBBsKTTKST.','..gGGBGGsKTTKSK.','..bBBGBBssKKSSS.','.gGGBGGBsssSSKS.','.bBBGBBGKsSSSSS.','.gGGBGGBKKsKSKS.','.bBBGBBG.KssSSK.','.gGGBGG...KKKK..','.bBBGB..........','..GGB...........','..bB............']); // headdress and skull
// khopesh: grip, shaft, sickle blade
[[53,38],[54,37],[54,36],[55,35]].forEach(([x,y])=>{w.px(x,y,'z');w.px(x+1,y,'R');});
w.rect(53,39,3,1,'G');w.rect(54,34,4,1,'G');
[[56,33],[57,32],[57,31],[58,30],[58,29],[59,28]].forEach(([x,y])=>{w.px(x,y,'z');w.px(x+1,y,'Z');});
[[60,27,3],[61,26,4],[63,25,4],[65,24,4],[67,23,4],[69,22,3],[70,21,3],[71,20,3],[72,19,3],[72,18,3],[72,17,2],[72,16,2],[71,15,2],[70,14,2]].forEach(([x,y,n])=>{for(let i=0;i<n;i++)w.px(x+i,y,i===n-1?'H':i===0?'z':'Z');});
w.limb(43,33,48,39,5,5,linen,true);w.limb(48,39,54,37,4,4,linen,false);w.rect(53,35,4,4,'S');w.rect(53,38,4,1,'s');w.px(54,36,'s');w.px(56,36,'s'); // front arm and hand
w.rect(49,37,2,5,'G');w.px(50,38,'Y');
w.outline('K');w.save('warrior_pixel');
// --- Stone block, 64x42 ---
const b=canvas(64,42);b.rect(0,0,64,42,'1');b.rect(0,0,64,1,'H');b.rect(0,1,64,3,'4');b.rect(0,4,64,1,'3');b.rect(0,41,64,1,'6');b.rect(0,40,64,1,'5');b.rect(63,1,1,41,'5');b.rect(0,5,1,36,'2');
let sd=11;const r=n=>{sd=(sd*1103515245+12345)&0x7fffffff;return (sd>>8)%n;};
for(let i=0;i<70;i++){const x=r(60)+1,y=r(34)+5,n=r(4)+1;b.rect(x,y,n,1,r(2)?'2':'3');}
b.rect(0,9,64,1,'g');b.rect(0,10,64,1,'G');b.rect(0,27,64,1,'5');b.rect(0,28,64,1,'g');b.rect(1,11,62,16,'3');for(let i=0;i<24;i++)b.rect(r(58)+2,r(14)+12,r(3)+1,1,'5');
b.map(5,12,['..4444..','.44..44.','.4....4.','.44..44.','..4444..','44444444','44444444','...44...','...44...','...44...','...44...','...44...','...44...']); // ankh
b.map(18,13,['...444444444....','.44444444444444.','................','...4444444......','.44TtKKKtT444...','44TTKKKKKTT.444.','.44TtKKKtT44....','...4444444......','....4...44......','....4....44..4..','...44.....444...']); // eye
b.map(39,12,['...44...','..4444..','.444444.','4444TT44','.444444.','..4444..','...44...','..4444..','.44..44.','44....44','.44..44.','..4444..','........']);
b.map(51,12,['.4444444','.4.4.4.4','.4.4.4.4','........','44.44.44','.44.44.4','........','.4444444','......44','..44444.','.44.....','.4444444'].map(r=>r.slice(0,8)));
[[20,30],[21,31],[21,32],[22,33],[23,33],[24,34],[24,35],[23,36],[23,37],[50,31],[49,32],[49,33],[48,34]].forEach(([x,y])=>{b.px(x,y,'6');b.px(x+1,y,'2');});
b.save('block_pixel');
