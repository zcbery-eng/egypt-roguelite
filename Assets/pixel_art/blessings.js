// Draws the blessing medallions (20x20) and the card they are offered on.
// Usage: node blessings.js <game folder>
const {PixelCanvas}=require('./pixel_canvas.js');
const OUT=process.argv[2]+'/blessings/';
const SYMBOLS={
 // Lioness under a sun disc
 sekhmet:['....RRR....','...RPPPR...','...RPPPR...','..Y.RRR.Y..','.YGGGGGGGY.','.GGGGGGGGG.','.GKTGGGTKG.','.gGGGGGGGg.','..GGHHHGG..','..gHHKHHg..','...gHHHg...','....ggg....'],
 // Eye of Horus
 horus:['............','..YYYYYYYY..','.Y........Y.','...HHHHHH...','.YHHBBBBHHY.','YHHBBKKBBHHY','.YHHBBBBHHY.','...YYYYYY...','....Y..YY...','...YY....Y..','...Y...Y.Y..','........YY..'],
 // Set's square-eared beast
 set:['.RR....RR...','.RR....RR...','.RR....RR...','..RR..RR....','..RRRRRRR...','.RRRRRRRRR..','.RRYRRRRRRR.','.RRRRRRRRRRR','..RRRRr.rRRR','...RRRr...RR','...RRRr.....','..RRRRRr....'],
 // Crocodile, jaws open
 sobek:['............','..CC........','.CTTC.......','CCCCCCCCCCC.','CCCCCCCCCCCC','CCC.H.H.H.H.','CCt.........','CCt.H.H.H.H.','CCCCCCCCCCC.','.CCCCCCCCC..','..tttttt....','............'],
 // Jackal head
 anubis:['..D.....D...','..DD...DD...','..DdD.DdD...','..DDDDDDD...','..DDDDDDDD..','..DDYDDDDDD.','..DDDDDDDDDD','..DDDDDddd..','..GDDDDd....','..BGDDDd....','..GBGDDd....','..BGBGDd....'],
 // Knot of Isis
 isis:['...RRRRRR...','..RR....RR..','..R......R..','..RR....RR..','...RR..RR...','.YYYYYYYYYY.','.RR.RRRR.RR.','.R..RRRR..R.','.R..RRRR..R.','.R..RRRR..R.','....RRRR....','...RRRRRR...']};
for(const [name,rows] of Object.entries(SYMBOLS)){const c=new PixelCanvas(20,20);
 for(let y=0;y<20;y++)for(let x=0;x<20;x++){const d=Math.hypot(x-9.5,y-9.5);if(d<9.9)c.px(x,y,d>8.9?'K':d>7.9?(x+y<17?'Y':'G'):name==='set'||name==='isis'||name==='sekhmet'?'b':name==='anubis'?'W':'b');}
 c.map(10-Math.ceil(rows[0].length/2),4,rows);c.save(OUT+name+'/icon.png');}
// Card: plain and selected, side by side
const W=120,H=150,card=new PixelCanvas(W*2,H);
for(const s of [0,1]){const x=s*W,edge=s?'Y':'g',inner=s?'G':'z';
 card.rect(x,0,W,H,'K');card.rect(x+1,1,W-2,H-2,edge);card.rect(x+3,3,W-6,H-6,'K');card.rect(x+4,4,W-8,H-8,s?'7':'8');
 card.rect(x+6,6,W-12,1,inner);card.rect(x+6,H-7,W-12,1,inner);card.rect(x+6,6,1,H-12,inner);card.rect(x+W-7,6,1,H-12,inner);
 for(const [cx,cy] of [[2,2],[W-9,2],[2,H-9],[W-9,H-9]]){card.rect(x+cx,cy,7,7,'K');card.rect(x+cx+1,cy+1,5,5,s?'B':'b');card.rect(x+cx+2,cy+2,3,3,s?'T':'t');}
 for(let i=14;i<W-14;i+=6)card.rect(x+i,10,3,2,s?'B':'b');
 card.rect(x+20,86,W-40,1,inner);card.rect(x+W/2-2,85,4,3,s?'T':'t');}
card.save(process.argv[2]+'/ui/card.png');
