// Generates the oasis ambience and the sounds of shallow water.
// Usage: node oasis_sounds.js <game folder>
// The two loops repeat without a seam: noise is cross-faded into its own start,
// and every single sound that passes the end continues at the beginning.
const fs=require('fs'),OUT=process.argv[2]+'/audio/placeholder/',R=22050;
let seed=11;const rnd=()=>{seed=(seed*1664525+1013904223)>>>0;return seed/2147483648-1;},pick=(a,b)=>a+(rnd()+1)/2*(b-a);
const TAU=Math.PI*2;
// --- Building blocks ---
// Noise between two frequencies, `seconds` long and seamless
function noise(seconds,low,high){const n=seconds*R,fade=R,a=new Float64Array(n+fade),kl=1-Math.exp(-TAU*high/R),kh=1-Math.exp(-TAU*low/R);let x=0,x2=0,y=0,y2=0;
 for(let i=-R;i<n+fade;i++){x+=kl*(rnd()-x);x2+=kl*(x-x2);y+=kh*(x2-y);y2+=kh*(x2-y-y2);if(i>=0)a[i]=x2-y-y2;}
 const o=new Float64Array(n);for(let i=0;i<n;i++){const t=i/fade;o[i]=t<1?a[i]*Math.sin(t*Math.PI/2)+a[n+i]*Math.cos(t*Math.PI/2):a[i];}
 let m=0;for(const v of o)m+=v*v;m=Math.sqrt(m/n);return o.map(v=>v/m);}
// Slow swell between 0 and 1 that fits the loop
const swell=(i,n,parts)=>parts.reduce((s,[turns,phase])=>s+Math.sin(TAU*(turns*i/n+phase)),0)/parts.length/2+.5;
function add(ch,at,seconds,pan,fn){const n=ch[0].length,start=Math.round(at*R),len=Math.round(seconds*R),l=Math.cos((pan+1)*Math.PI/4),r=Math.sin((pan+1)*Math.PI/4);
 for(let i=0;i<len;i++){const v=fn(i/R,i/len),k=(start+i)%n;ch[0][k]+=v*l;ch[1][k]+=v*r;}}
// --- Oasis at dusk: breeze, palm leaves, crickets, drops, frogs and a dove. 32 seconds ---
const LENGTH=32,n=LENGTH*R,night=[new Float64Array(n),new Float64Array(n)];
night.forEach((ch,c)=>{const wind=noise(LENGTH,90,420),leaves=noise(LENGTH,1800,5200);
 for(let i=0;i<n;i++){const gust=swell(i,n,[[2,.1+c*.04],[3,.55],[5,.3+c*.05]]);ch[i]+=wind[i]*(.012+.03*gust)+leaves[i]*.010*Math.pow(gust,3);}});
// Crickets take turns, each with its own pitch, place and pace
for(const [pitch,pan,pace,level,rests] of [[4350,-.7,.82,.010,[[7,13],[24,29]]],[4700,.6,.97,.007,[[0,5],[15,21]]],[3950,.1,1.23,.005,[[10,18]]]])
 for(let t=pick(0,.5);t<LENGTH;t+=pace*pick(.96,1.05)){if(rests.some(([a,b])=>t>a&&t<b))continue;
  for(let k=0;k<3;k++)add(night,t+k*.048,.032,pan,(s,u)=>Math.sin(TAU*pitch*s)*Math.pow(Math.sin(Math.PI*u),2)*level*(k===2?.7:1));}
// Water dripping from the plants: short rising bubbles
for(let t=0;t<LENGTH;t+=pick(.12,.75)){const f=pick(520,1500),d=pick(.03,.075),level=pick(.004,.017);let ph=0;add(night,t,d,pick(-.8,.8),(s,u)=>{ph+=TAU*f*(1+u*.55)/R;return Math.sin(ph)*level*Math.min(1,u*12)*Math.pow(1-u,1.8);});}
for(const [t,pan,f] of [[8.6,-.6,270],[9.3,-.6,262],[21.2,.7,310],[21.8,.7,300],[22.5,.7,304]])
 add(night,t,.26,pan,(s,u)=>Math.tanh(Math.sin(TAU*f*s)*2+Math.sin(TAU*f*2.02*s))*Math.pow(.5+.5*Math.sin(TAU*31*s),2)*Math.sin(Math.PI*u)*.014);
for(const [t,pan] of [[14.4,.35],[28.6,-.35]])[[0,.34,455],[.5,.62,430],[1.3,.5,424]].forEach(([dt,d,f])=>{let ph=0;add(night,t+dt,d,pan,(s,u)=>{ph+=TAU*(f+10*Math.sin(Math.PI*u)+3*Math.sin(TAU*5*s))/R;return (Math.sin(ph)+.18*Math.sin(2*ph))*Math.pow(Math.sin(Math.PI*u),1.3)*.020;});});
// --- Waterfall, 8 seconds ---
const m=8*R,body=noise(8,160,900),hiss=noise(8,1200,4200),rumble=noise(8,50,160),fall=new Float64Array(m);
for(let i=0;i<m;i++)fall[i]=body[i]*(.6+.12*swell(i,m,[[3,0],[7,.4]]))+hiss[i]*(.3+.12*swell(i,m,[[5,.2],[11,.7]]))+rumble[i]*.35;
for(let t=0;t<8;t+=pick(.03,.11)){const f=pick(350,1100),d=pick(.02,.05);let ph=0;add([fall,new Float64Array(m)],t,d,-1,(s,u)=>{ph+=TAU*f*(1+u*.6)/R;return Math.sin(ph)*.5*Math.sin(Math.PI*u);});}
// --- A small splash, and one step through water ---
function short(seconds,fn){const a=new Float64Array(Math.round(seconds*R));fn(a);return a;}
function burst(a,{gain,from,to,attack,power}){let lo=0,bp=0;a.forEach((_,i)=>{const u=i/a.length,k=2*Math.sin(Math.PI*from*Math.pow(to/from,u)/R);const hi=rnd()-lo-bp;bp+=k*hi;lo+=k*bp;a[i]+=bp*gain*Math.min(1,i/R/attack)*Math.pow(1-u,power);});}
function bubble(a,at,f,d,gain){let ph=0;const s=Math.round(at*R),len=Math.round(d*R);for(let i=0;i<len&&s+i<a.length;i++){const u=i/len;ph+=TAU*f*(1+u*.7)/R;a[s+i]+=Math.sin(ph)*gain*Math.min(1,u*10)*Math.pow(1-u,1.6);}}
const small=short(.34,a=>{burst(a,{gain:.8,from:1900,to:380,attack:.008,power:2.6});bubble(a,.05,360,.09,.35);bubble(a,.12,520,.07,.25);bubble(a,.19,700,.05,.15);});
const wade=short(.26,a=>{burst(a,{gain:.7,from:900,to:320,attack:.05,power:2});bubble(a,.04,300,.08,.3);bubble(a,.11,430,.06,.2);});
// --- Writing. Loops carry their loop points, which Godot reads when importing ---
function write(name,channels,peak,loops){const len=channels[0].length,count=channels.length;let top=0,e=0;for(const c of channels)for(const v of c)top=Math.max(top,Math.abs(v));
 const data=Buffer.alloc(len*count*2);for(let i=0;i<len;i++)for(let c=0;c<count;c++){const v=channels[c][i]/top*peak;e+=v*v;data.writeInt16LE(Math.round(v*32767),(i*count+c)*2);}
 const fmt=Buffer.alloc(24);fmt.write('fmt ',0);fmt.writeUInt32LE(16,4);fmt.writeUInt16LE(1,8);fmt.writeUInt16LE(count,10);fmt.writeUInt32LE(R,12);fmt.writeUInt32LE(R*count*2,16);fmt.writeUInt16LE(count*2,20);fmt.writeUInt16LE(16,22);
 const smpl=Buffer.alloc(loops?68:0);if(loops){smpl.write('smpl',0);smpl.writeUInt32LE(60,4);smpl.writeUInt32LE(Math.round(1e9/R),16);smpl.writeUInt32LE(60,20);smpl.writeUInt32LE(1,36);smpl.writeUInt32LE(0,52);smpl.writeUInt32LE(len,56);}
 const head=Buffer.alloc(8);head.write('data',0);head.writeUInt32LE(data.length,4);const riff=Buffer.alloc(12);riff.write('RIFF',0);riff.writeUInt32LE(4+fmt.length+smpl.length+8+data.length,4);riff.write('WAVE',8);
 fs.writeFileSync(OUT+name+'.wav',Buffer.concat([riff,fmt,smpl,head,data]));const step=Math.max(...channels.map(c=>Math.abs(c[0]-c[len-1])))/top*peak;
 console.log(name.padEnd(14),(len/R).toFixed(2)+'s','rms',Math.sqrt(e/len/count).toFixed(3),'jump at the seam',step.toFixed(4));}
write('oasis_night',night,.5,true);write('waterfall',[fall],.5,true);write('splash_small',[small],.4,false);write('wade',[wade],.35,false);
