// Draws the frame around the player's health bar.
// Usage: node hud.js <output.png>
const {PixelCanvas}=require('./pixel_canvas.js');
const {HEAD}=require('./jackal_mask.js');
const c=new PixelCanvas(160,30);
// Bar frame. The health bar itself is drawn by the game at x=29, y=11, 120x8.
c.rect(24,8,128,14,'G');c.rect(24,8,128,1,'Y');c.rect(24,21,128,1,'g');c.rect(28,10,122,10,'K');
for(let x=32;x<148;x+=6){c.rect(x,8,3,1,'B');c.rect(x,21,3,1,'b');}
// Lotus cap on the far end
c.rect(151,7,3,16,'G');c.rect(154,9,2,12,'B');c.rect(156,11,2,8,'G');c.rect(151,7,3,1,'Y');c.px(154,14,'T');c.px(154,15,'T');
// Medallion with the player's mask
for(let y=0;y<30;y++)for(let x=0;x<30;x++){const d=Math.hypot(x-14.5,y-14.5);if(d<14)c.px(x,y,d>12.6?(y<12?'Y':y>20?'g':'G'):d>11.4?'B':d>10.6?'g':'f');}
c.map(7,6,HEAD);
c.outline('K');c.save(process.argv[2]);
