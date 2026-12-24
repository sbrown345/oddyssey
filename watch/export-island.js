const island=await Bun.file(new URL('../island.js',import.meta.url)).text();
const geometry=(await Bun.file(new URL('../scheria-geometry.js',import.meta.url)).text()).replace(/^export .*;$/m,'');
const terrainCode=island.slice(island.indexOf('const stops'),island.indexOf('function makeObjectGroups'));
const map = new Function(geometry+terrainCode+'\nreturn {stops, terrain, groundHeight, onTrail};')();
const {stops,terrain,groundHeight,onTrail}=map;
const west=-68, south=-24, width=33,height=43;
const tiles=[], sunShade=[];
for(let j=0;j<height;j++)for(let i=0;i<width;i++){
  const x=west+i*4+2,z=south+j*4+2;
  const kind=terrain(x,z);
  const type=kind==='water'?0:onTrail(x,z)?3:kind==='sand'?2:1;
  const elevation=groundHeight(x,z);
  tiles.push(type===0 ? 0 : Math.round(elevation*4)*4+type);
  let coverage=0;
  if(type!==0) {
    for(const offsetZ of [-1.5,-.5,.5,1.5]) for(const offsetX of [-1.5,-.5,.5,1.5]) {
      for(let t=.25;t<=18;t+=.25) {
        if(groundHeight(x+offsetX-2.4*t,z+offsetZ-.92*t)>elevation+t+.02) {
          coverage++;
          break;
        }
      }
    }
  }
  sunShade.push(Math.round(coverage/4));
}
const smoothAreas=[
  {name:'River mouth and washing pools', west:-48, east:20, south:-12, north:36, sand:true},
  {name:'West hillside', west:-40, east:0, south:36, north:96},
  {name:'Western coastal hills', west:-56, east:-32, south:28, north:108, sand:true},
  {name:"Athena's grove", west:-32, east:16, south:28, north:64, trailFrom:36},
  {name:'Eastern headland', west:12, east:44, south:20, north:72},
  {name:'Palace approach', west:4, east:40, south:96, north:116, trailFrom:96, meetSouth:true},
  {name:'Northwest uplands', west:-52, east:8, south:92, north:120, sand:true},
  {name:'Northern ridge', west:-24, east:40, south:116, north:144, sand:true},
];
const areaCells=smoothAreas.map(area=>{
  const col=(area.west-west)/4, row=(area.south-south)/4;
  const cols=(area.east-area.west)/4, rows=(area.north-area.south)/4;
  if(![col,row,cols,rows].every(Number.isInteger)||cols<=0||rows<=0||col<0||row<0||col+cols>width||row+rows>height)
    throw Error(`${area.name} must cover whole tiles inside the map`);
  return {col,row,cols,rows,trailRow:area.trailFrom===undefined?height:(area.trailFrom-south)/4,
    meetSouth:area.meetSouth,sand:area.sand};
});
const hillWest=Math.min(...areaCells.map(a=>a.col)), hillSouth=Math.min(...areaCells.map(a=>a.row));
const hillWidth=Math.max(...areaCells.map(a=>a.col+a.cols))-hillWest;
const hillHeight=Math.max(...areaCells.map(a=>a.row+a.rows))-hillSouth;
function hillCell(col,row) {
  if(col<0 || col>=width || row<0 || row>=height)return false;
  const material=tiles[row*width+col]%4;
  return areaCells.some(a=>col>=a.col&&col<a.col+a.cols&&row>=a.row&&row<a.row+a.rows&&
    (material===1 || (material===2 && a.sand) || (material===3 && row>=a.trailRow)));
}
function corner(col,row,tileRow,fallback) {
  const cells=[[col-1,row-1],[col,row-1],[col-1,row],[col,row]];
  const join=tileRow===row && areaCells.some(a=>a.meetSouth&&a.row===row&&col>a.col&&col<a.col+a.cols);
  if(join&&hillCell(col-1,row)&&hillCell(col,row)) {
    const left=tiles[(row-1)*width+col-1], right=tiles[(row-1)*width+col];
    if(left&&right)return Math.round(((left>>2)+(right>>2))/2);
  }
  if (!cells.every(([x,z])=>hillCell(x,z))) return fallback;
  return Math.round(cells.reduce((sum,[x,z])=>sum+(tiles[z*width+x]>>2),0)/4);
}
const hills=[];
for(let row=hillSouth;row<hillSouth+hillHeight;row++){
  for(let col=hillWest;col<hillWest+hillWidth;col++){
    const height=tiles[row*width+col]>>2;
    const corners=[[col,row],[col+1,row],[col+1,row+1],[col,row+1]].map(([x,z])=>corner(x,z,row,height));
    const shape=hillCell(col,row)&&corners.some(h=>h!==height);
    hills.push(shape ? corners.reduce((bits,h,i)=>bits|(h<<(i*6)),0) : 0);
  }
}
const field=(name,list)=>`    const ${name} = [\n${Array.from({length:Math.ceil(list.length/24)},(_,i)=>'        '+list.slice(i*24,i*24+24).join(',')).join(',\n')}\n    ] as Array<Number>;\n`;
function onLand(x,z) {
  return Math.abs(x-21)<2.3 && z>=70 && z<=96 ||
    terrain(Math.floor(x/4)*4+2,Math.floor(z/4)*4+2)!=='water';
}
function walk(start,goal) {
  const id=(x,z)=>x+','+z;
  const nodes=[[start.x,start.z,-1]], seen=new Set([id(start.x,start.z)]);
  for (let i=0;i<nodes.length;i++){
    const [x,z]=nodes[i];
    if(x===goal.x && z===goal.z) {
      const path=[];
      for(let p=i;p!==-1;p=nodes[p][2]) path.push(nodes[p].slice(0,2));
      return path.reverse();
    }
    const directions=[[1,1],[0,1],[-1,1],[1,0],[-1,0],[1,-1],[0,-1],[-1,-1]];
    directions.sort(([a,b],[c,d])=>Math.hypot(x+a-goal.x,z+b-goal.z)-Math.hypot(x+c-goal.x,z+d-goal.z));
    for(const [dx,dz] of directions){
      const a=x+dx,b=z+dz,key=id(a,b);
      if(seen.has(key)||!onLand(a,b)||!onLand(x+dx*.5,z+dz*.5))continue;
      seen.add(key);
      nodes.push([a,b,i]);
    }
  }
  throw Error('No path to '+goal.name);
}
const route=[ [stops[0].x,stops[0].z] ], locations=[0];
for(let i=1;i<stops.length;i++){
  const steps=walk(stops[i-1],stops[i]).slice(1);
  steps.forEach((point,n)=>{if(n%2===1||n===steps.length-1)route.push(point)});
  locations.push(route.length-1);
}
const market=route.findIndex(([x,z])=>x===21&&z===92);
if(market<0)throw Error('The trail must pass through the marketplace');
locations.splice(locations.length-1,0,market);
const costs=`import Toybox.Lang;\n\nmodule IslandData {\n    const WEST = ${west};\n    const SOUTH = ${south};\n    const WIDTH = ${width};\n    const HEIGHT = ${height};\n`+
  `    const HILL_COL = ${hillWest};\n    const HILL_ROW = ${hillSouth};\n    const HILL_WIDTH = ${hillWidth};\n    const HILL_HEIGHT = ${hillHeight};\n`+field("HILLS",hills)+
  field('TILES',tiles)+field('SUN_SHADE',sunShade)+field('ROUTE_X',route.map(p=>p[0]))+field('ROUTE_Z',route.map(p=>p[1]))+
  field('ROUTE_Y',route.map(([x,z])=>Math.round(groundHeight(x,z)*4)))+field('STOPS',locations)+
  `    const LABELS = ["River mouth", "Washing pools", "Athena's grove", "Twin harbours", "Marketplace", "Arete's hall"] as Array<String>;\n`+
  `    const TALES = ["Washed ashore, alone.", "Find six places on the path.", "Nausicaa washed here,", "and gave you clothes.", "Wait here, Nausicaa", "said, until I reach town.", "A harbour on each side,", "and ships pulled up to dry.", "Stone paving and oars.", "These people love ships.", "Gold and silver dogs", "guard it. Ask the queen."] as Array<String>;\n}\n`;
await Bun.write(new URL('source/IslandData.mc',import.meta.url),costs);
