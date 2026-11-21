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
  field('TILES',tiles)+field('SUN_SHADE',sunShade)+field('ROUTE_X',route.map(p=>p[0]))+field('ROUTE_Z',route.map(p=>p[1]))+
  field('ROUTE_Y',route.map(([x,z])=>Math.round(groundHeight(x,z)*4)))+field('STOPS',locations)+
  `    const LABELS = ["River mouth", "Washing pools", "Athena's grove", "Twin harbours", "Marketplace", "Arete's hall"] as Array<String>;\n}\n`;
await Bun.write(new URL('source/IslandData.mc',import.meta.url),costs);
