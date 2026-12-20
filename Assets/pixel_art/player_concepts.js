// Draws the player's standing pose in three candidate looks, side by side.
// Usage: node player_concepts.js <output.png>
const {PixelCanvas,PALETTE}=require('./pixel_canvas.js');
const {khopesh}=require('./khopesh.js');
Object.assign(PALETTE,{N:'a0623c',n:'74422a',m:'4a291b',D:'4a4452',d:'2a2630',C:'35b5ad',c:'17595c'});
const SKIN=['N','N','n'],DARK=['n','m','m'];
const TORSO=['...nNNNNNNNNN..','..nnNNNNnNNNNN.','..nnNNNNnNNNNN.','..nnnNNnnnNNN..','...nnnNNNnNN...','...nnNNnNnNN...','...nnnNNnNNN...','....nnNNnNN....','....nnNNNNN....'];
const COLLAR=['...gGYGYGYGYG..','..gGBTBTBTBTGG.','..gGGGGYGGGGGG.','....gGGGGGGG...'];
const KILT=['...gGGYTTYGGG...','...gGGGTTGGGG...','...bBBGYYGBBBB..','...bBBGTYGBBBB..','..bbBBGYYGBBBBB.','..bbBbGTYGBbBBB.','..bbBbGYYGBbBBB.','..gGGGGTYGGGGGG.','......GYYG......','.......GG.......'];
const HEADS={
 bare:[2,16,['....dddddd....','...dDdDdDdd...','..dDdDdDdddd..','..dDddDddddd..','..GGGGGYGGYG..','..dddnNNNNNN..','..ddnNmmmNmm..','..ddnNNTwNNT..','..dnnNNNNNNNN.','..dnnNNNNNNN..','...nnnNNmmmN..','...nnnnNNNNN..','....nnndddN...','....nnn.dd....']],
 jackal:[1,13,['...dD...dD......','...dD...dD......','...dGD..dGD.....','...dGD..dGD.....','...dGDddDGD.....','...dGDDDDGD.....','...dDDDDDDDd....','..ddDDDDDDDDd...','..dGGGGDDDDDDd..','..ddDDGTTGDDDDd.','..gGDDDGGDDDDDDD','..bBDDDDDDDDDDdK','..gGDddDDDDDddd.','..bBdddDDddd....','..gGBBddd.......','..bBGGBB........','..gGBBGG........']],
 hood:[1,16,['......cCCCc.....','....ctCCCCCc....','...cttCCCCCCc...','..ctttCCCCCCCc..','..cttCCCCCCCCC..','..cttCCGGGGGGC..','..cttCGdddddd...','..cttCGdddddd...','..cttCGdTwdTd...','..cttCGdddddd...','..cttCCGdddd....','..ctttCCGGGG....','...ctttCCCCC....','...ccttttCC.....']]};
function draw(look){
 const c=new PixelCanvas(96,72,12,8,62),bend=x=>Math.round(2.2*Math.sin(x/3.2));
 // scarf tails trail behind: the player's color, and it will show movement
 for(let x=0;x<22;x++){const w=x<15?4:3;for(let j=0;j<w;j++)c.px(31-x,30+x*.35+bend(x)+j,j===0?'C':j===w-1?'c':'t');}
 for(let x=0;x<15;x++)for(let j=0;j<3;j++)c.px(31-x,32+x*.75+bend(x+4)+j,j===0?'t':'c');
 // far arm, far leg
 c.limb(31,32,27,39,4,4,DARK,false);c.limb(27,39,29,46,4,3,DARK,false);c.rect(27,43,4,2,'g');c.rect(27,46,4,3,'m');
 c.limb(33,48,30,55,6,5,DARK,false);c.limb(30,55,27,61,4,3,DARK,false);c.rect(26,56,4,4,'g');c.rect(25,61,7,2,'m');
 // near leg with a gold greave
 c.limb(40,48,44,54,6,5,SKIN,false);c.limb(44,54,44,61,5,4,SKIN,false);c.rect(42,55,4,5,'G');c.rect(45,55,1,5,'Y');c.rect(42,55,1,5,'g');c.rect(42,61,8,2,'n');c.rect(43,61,1,1,'G');c.rect(46,61,1,1,'G');
 c.map(28,32,TORSO);c.map(28,40,KILT);c.map(28,29,COLLAR);
 const [x,y,rows]=HEADS[look];
 if(look==='bare')c.rect(33,28,6,3,'n');
 c.map(28+x-1,y,rows);
 // scarf wrapped at the neck
 c.rect(31,29,10,2,'C');c.rect(31,31,9,1,'t');c.rect(30,30,2,2,'c');
 // sword arm
 khopesh(c,52,42,-28);
 c.limb(43,34,46,40,5,5,SKIN,false);c.limb(46,40,51,42,4,4,SKIN,false);c.rect(47,39,2,5,'G');c.rect(49,39,1,5,'Y');c.rect(50,40,4,4,'N');c.rect(50,43,4,1,'n');c.map(41,31,['.GYG.','gGGGY','gGGGG','.gGG.']);
 c.outline('K');return c;
}
const sheet=new PixelCanvas(96*3,72);['bare','jackal','hood'].forEach((l,i)=>sheet.stamp(draw(l),i*96,0));
sheet.save(process.argv[2]);
