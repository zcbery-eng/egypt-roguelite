// Draws the undead warrior's sprite sheet: one animation per row, 128x80 frames.
// Usage: node undead_warrior.js <output.png> [preview.png]
const {PixelCanvas}=require('./pixel_canvas.js');
const {khopesh}=require('./khopesh.js');
const FW=128,FH=80,COLS=8,GROUND=62,CX=36; // the body is drawn around x=36, feet on y=62
const LINEN=['W','L','l'],SHADE=['L','l','l'];
const RIBS=['.lLLLLLWWLW.','.lLLLLWWWWW.','.lKKLLKKWWW.','.llLLLLLLWW.','..lKLLKKWW..','..lLLLLLWW..','..llLLLLW...','..lLKLLWW...'];
const KILT=['.gGGGYYGGYYGg...','.gGYTTYGRRGGg...','.lLLWWWLRRRLW...','.lLLLWWWRRRWW...','.lLLWLWWRrRLWW..','lLLLWLWWRrRLWW..','lLLLWLWWRRRLWW..','lLLWWLWWRrRLWWW.','lLLWLLWLRrRLLWW.','lLLWLLWLRrRLLWW.','l.LW.LW.RRRL.WW.','l.L..L..RrR...W.','........r.R.....'];
const COLLAR=['..GYTYGYTYGYG...','.gGTGYTGYTGYTG..','.gGGTGGYTGGTGGg.','..gGGGTGGGTGGg..','....gGGGGGGg....'];
const HEAD=['....gGGYYYG.....','...gBBGBBGBYG...','..gGGBGGBGGBGY..','..bBBGBBGBGGGG..','..gGGBGGBSSSSSS.','..bBBGBBGSSSSSS.','..gGGBGGsSKKSSK.','..bBBGBBsKTTKST.','..gGGBGGsKTTKSK.','..bBBGBBssKKSSS.','.gGGBGGBsssSSKS.','.bBBGBBGKsSSSSS.','.gGGBGGBKKsKSKS.','.bBBGBBG.KssSSK.','.gGGBGG...KKKK..','.bBBGB..........','..GGB...........','..bB............'];
const recolor=(rows,from,to)=>rows.map(r=>r.replace(new RegExp(from,'g'),to));

function leg(c,hip,foot,near){
 const [hx,hy]=hip,[fx,fy]=foot,kx=(hx+fx)/2+2.5,ky=(hy+fy-2)/2,pal=near?LINEN:SHADE;
 c.limb(hx,hy,kx,ky,6,5,pal);c.limb(kx,ky,fx,fy-2,5,4,pal);
 c.rect(Math.round(fx)-2,fy-1,near?8:7,2,near?'L':'l');if(near)c.rect(Math.round(fx)+2,fy-1,4,1,'W');
}
// Everything is relative to the standing pose. x: lean at the chest, y: crouch.
function draw({x=0,y=0,headX=0,headY=0,near=[42,62],far=[28,62],hand=[55,37],blade=-60,farHand=[27,48],sway=0,eyes='normal',smear=0,mound=0,drop=null}){
 const c=new PixelCanvas(FW,FH,FW/2-CX,FH-GROUND-2,GROUND),hipX=x*.4;
 if(mound<1){
  const ex=(30+x+farHand[0])/2-2,ey=(32+y+farHand[1])/2;
  c.limb(30+x,32+y,ex,ey,4,4,SHADE);c.limb(ex,ey,farHand[0],farHand[1],4,3,SHADE);c.rect(farHand[0]-2,farHand[1],4,3,'s');
 }
 leg(c,[33+hipX,48+y],far,false);leg(c,[40+hipX,48+y],near,true);
 c.map(30,33+y,RIBS,j=>x*(1-.6*j/8));
 c.map(28,41+y,KILT,j=>hipX+sway*j/12);
 c.map(28,29+y,COLLAR,()=>x);
 let head=HEAD;
 if(eyes==='bright')head=recolor(head,'T','w');
 if(eyes==='out')head=recolor(head,'T','K');
 const hx=28+x+headX,hy=14+y+headY;
 c.map(hx,hy,head);
 if(eyes==='bright')[[8,6],[8,9],[13,6],[13,9],[9,5],[10,5]].forEach(([i,j])=>c.px(hx+i,hy+j,'T'));
 if(drop)khopesh(c,...drop);
 else{
  const sx=43+x,sy=33+y,dx=hand[0]-sx,dy=hand[1]-sy,raised=hand[1]<sy;
  khopesh(c,hand[0],hand[1],blade);
  const ex=sx+dx/2+(raised?3:-1),ey=sy+dy/2+(raised?1:3);
  c.limb(sx,sy,ex,ey,5,5,LINEN);c.limb(ex,ey,hand[0],hand[1],4,4,LINEN);
  c.rect(hand[0]-2,hand[1]-2,4,4,'S');c.rect(hand[0]-2,hand[1]+1,4,1,'s');
 }
 // Linen and sand piling up as it falls apart
 if(mound)for(let i=-17;i<=17;i++){const top=Math.round(mound*9*Math.pow(1-(i/18)**2,.8)+((i*7)%3?0:1)*(mound>.4));for(let j=0;j<top;j++)c.px(CX+i,GROUND-j,j===top-1?'W':(i*3+j*5)%7===0?'l':j<2?'l':'L');}
 if(mound>=1){c.map(34,GROUND-15,eyes==='out'?recolor(HEAD,'T','K').slice(4,14).map(r=>'........'+r.slice(8)):[]);c.map(22,GROUND-8,['.gGBBGGBBG','gGGBBGGBB.','.bGGBBGG..']);c.rect(44,GROUND-5,3,4,'R');}
 c.outline('K');
 if(smear){ // the arc the blade just travelled, matching the attack's reach
  for(let a=-32;a<=36;a+=.4){const f=(a+32)/68,thick=(smear===1?15:7)*Math.pow(f,.7);for(let r=39-thick;r<=39;r+=.4){const q=a*Math.PI/180,X=47+r*Math.cos(q),Y=34+r*Math.sin(q);const edge=r>37.5;if(smear===2&&((Math.round(X)+Math.round(Y))&1))continue;c.px(X,Y,edge?'w':r>33?'H':'G');}}
 }
 return c;
}
const stance=[8,4,0,-4,-8,-3,3,7],lift=[0,0,0,0,0,3,4,2];
const walk=[...Array(8)].map((_,i)=>{const k=(i+4)%8,bob=[1,0,-1,0][i%4];
 return {x:2,y:bob,near:[40+stance[i],62-lift[i]],far:[33+stance[k],62-lift[k]],hand:[55,37+bob],blade:-58,farHand:[29+Math.round(stance[i]/2),48+bob],sway:-stance[i]/5};});
const ROWS={
 idle:[{},{y:1,hand:[55,38]},{y:1,hand:[55,38],headY:1},{hand:[55,38]}],
 walk,
 windup:[{x:-1,hand:[54,28],blade:-80},{x:-2,y:1,hand:[51,22],blade:-100,near:[44,62]},{x:-3,y:2,hand:[49,20],blade:-118,near:[45,62],farHand:[32,46]},{x:-3,y:2,hand:[49,20],blade:-122,near:[45,62],farHand:[33,45],eyes:'bright'}],
 strike:[{x:5,y:3,headX:1,hand:[58,38],blade:8,near:[50,62],far:[26,62],farHand:[22,44],sway:-3,smear:1},{x:6,y:4,headX:1,hand:[56,45],blade:24,near:[50,62],far:[26,62],farHand:[22,42],sway:-4,smear:2}],
 recover:[{x:6,y:5,headX:1,headY:1,hand:[56,46],blade:27,near:[50,62],far:[26,62],farHand:[24,47],sway:-2},{x:6,y:6,headX:1,headY:2,hand:[56,47],blade:24,near:[50,62],far:[26,62],farHand:[26,50]},{x:4,y:4,headX:1,headY:1,hand:[56,45],blade:8,near:[48,62],far:[27,62],farHand:[27,50]},{x:1,y:1,hand:[56,40],blade:-30,near:[44,62],farHand:[27,48]}],
 stagger:[{x:-6,y:1,headX:-3,headY:-1,hand:[50,26],blade:-35,near:[44,62],far:[22,62],farHand:[18,38],sway:4},{x:-5,y:3,headX:-2,headY:1,hand:[49,37],blade:0,near:[44,62],far:[22,62],farHand:[19,46],sway:2},{x:-2,y:2,headX:1,headY:1,hand:[51,40],blade:-15,near:[43,62],far:[25,62],farHand:[24,49]}],
 death:[{x:-6,y:2,headX:-3,hand:[50,28],blade:-30,near:[44,62],far:[22,62],farHand:[18,38],sway:4},{x:-3,y:9,headX:1,headY:1,eyes:'out',near:[46,62],far:[24,62],farHand:[22,55],mound:.2,drop:[54,48,30]},{x:0,y:20,headX:2,headY:2,eyes:'out',near:[46,62],far:[26,62],farHand:[24,61],mound:.5,drop:[50,58,-2]},{x:1,y:33,headX:2,headY:2,eyes:'out',near:[44,62],far:[28,62],farHand:[26,62],mound:.8,drop:[50,60,-6]},{x:0,y:60,eyes:'out',near:[40,62],far:[32,62],mound:1,drop:[50,60,-6]}]};
const sheet=new PixelCanvas(FW*COLS,FH*Object.keys(ROWS).length);
Object.values(ROWS).forEach((frames,r)=>frames.forEach((p,i)=>sheet.stamp(draw(p),i*FW,r*FH)));
sheet.save(process.argv[2]);
if(process.argv[3])sheet.save(process.argv[3],{scale:2,background:'2a2420'});
