// Blue lotus and papyrus, shared by the oasis's art scripts.
// Curved stem from the ground to a flower. `bend` pushes its middle sideways.
function stem(c,x0,y0,x1,y1,bend,[lit,dark]){const n=Math.ceil(Math.abs(y1-y0)*1.5);for(let i=0;i<=n;i++){const s=i/n,x=x0+(x1-x0)*s+Math.sin(s*Math.PI)*bend,y=y0+(y1-y0)*s;c.px(x,y,lit);if(s<.75)c.px(x+1,y,dark);}}
// Pointed petal, pale at its tip. Angles are from straight up.
function petal(c,x,y,angle,length,width,[tip,light,mid,dark]){for(let s=0;s<=1;s+=.02){const a=angle*(.75+s*.35),px=x+Math.sin(a)*length*s,py=y-Math.cos(a)*length*s,w=width*Math.sin(Math.PI*Math.min(1,.12+s*.88));
 for(let j=-w;j<=w;j+=.4){const u=j/Math.max(w,.01);c.px(px+Math.cos(a)*j,py+Math.sin(a)*j,s>.84?tip:u<-.35?light:u>.5||s<.2?dark:mid);}}}
const BACK=[')','B','B','b'],FRONT=[']',')','B','b'];
// Open blue lotus seen from the side, `size` pixels tall
function lotus(c,x,y,size,tilt=0){for(const a of [-1.3,1.3,-.78,.78,-.26,.26])petal(c,x,y,a+tilt,size*(1.02-Math.abs(a)*.08),size*.17,BACK);
 for(let n=-3;n<=3;n++){const a=n*.17+tilt;for(let r=size*.35;r<size*.62;r+=.5)c.px(x+Math.sin(a)*r,y-Math.cos(a)*r,r>size*.52?'Y':'G');}
 for(const a of [-1.02,1.02,-.5,.5,0])petal(c,x,y,a+tilt,size*(a?.78:.62),size*.17,FRONT);
 for(const a of [-1.25,1.25,0])petal(c,x,y+1,a+tilt,size*.32,1.2,['0','0','9','k']);}
// Closed bud
function bud(c,x,y,size,tilt=0){petal(c,x,y,tilt,size,size*.24,[']',')','B','b']);for(const a of [-.35,.35])petal(c,x,y+1,a+tilt,size*.6,1.3,['0','0','9','k']);}
// Head of papyrus: fine threads that droop under their own weight
function umbel(c,x,y,size,tilt=0){for(let n=-8;n<=8;n++){const a=n*.2+tilt,length=size*(1-Math.abs(n%2)*.16);for(let r=0;r<length;r+=.5){const f=r/length,px=x+Math.sin(a)*r,py=y-Math.cos(a)*r+Math.pow(f,2)*Math.abs(Math.sin(a))*size*.55;c.px(px,py,f>.88?(n%2?'0':'Y'):f>.5?'0':f>.22?'9':'k');}}}
// Long leaf arching to one side
function blade(c,x,y,length,lean){for(let s=0;s<=1;s+=.02){const px=x+lean*Math.pow(s,1.6),py=y-length*Math.sin(s*2.1)/Math.sin(Math.PI/2);c.px(px,py,s>.75?'0':'9');if(s<.7)c.px(px+1,py,'k');}}
module.exports={stem,petal,lotus,bud,umbel,blade};
