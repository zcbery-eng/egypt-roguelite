// Draws the weapon medallions (20x20) shown on weapon cards.
// Usage: node weapons.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const OUT=process.argv[2]+'/weapons/';
const SYMBOLS={
 khopesh:['.....HHH....','...HHZZZH...','..HZZ..ZZH..','.......zZH..','.......zZH..','......zZH...','.....zZH....','....zZH.....','...GGG......','...GrG......','..rr........','.GG.........'],
 daggers:['H..........H','HH........HH','.HZ......ZH.','..HZ....ZH..','...HZ..ZH...','....HZZH....','....ZHHZ....','.G.ZH..HZ.G.','..GG....GG..','..BGG..GGB..','.B........B.','G..........G'],
 spear:['.......HHHHH','.......HHZZH','......HHZzZH','......HZzZZH','......GzZZH.','.....CGGHH..','....tCCG....','...LltC.....','..Ll.t......','.Ll..t......','Ll..........','G...........']};
for(const [name,rows] of Object.entries(SYMBOLS)){const c=new PixelCanvas(20,20);
 for(let y=0;y<20;y++)for(let x=0;x<20;x++){const d=Math.hypot(x-9.5,y-9.5);if(d<9.9)c.px(x,y,d>8.9?'K':d>7.9?(x+y<17?'Y':'G'):'b');}
 c.map(4,4,rows);c.save(OUT+name+'/icon.png');}
