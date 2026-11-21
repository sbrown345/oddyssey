import { plus, sub, scale, dot, unit, cross, pigments, sunlight, world, scenes, hit, normalAt } from './scheria-geometry.js';

const stops = [
  { x:-16, z:1, look:0.16 },
  { x:-13, z:23, look:-0.18 },
  { x:-2, z:48, look:0.18 },
  { x:21, z:74, look:0 },
  { x:21, z:110, look:0 }
].map((stop,i)=>({...stop, name:scenes[i][1], book:scenes[i][2]}));
const route=[...stops.slice(0,3),{x:21,z:66},...stops.slice(3)];
const tileSize=4;
function onTrail(x,z) {
  return route.slice(1).some((end,i)=>{
    const start=route[i],dx=end.x-start.x,dz=end.z-start.z;
    const t=Math.max(0,Math.min(1,((x-start.x)*dx+(z-start.z)*dz)/(dx*dx+dz*dz)));
    return Math.hypot(x-start.x-t*dx,z-start.z-t*dz)<2.35;
  });
}
const chunkSize=16;
const activeRadius=2;
const mapBounds={ left:-68, right:61, bottom:-21, top:142 };

function coastDistance(x,z) {
  const islandEdge=Math.hypot((x+7)/47,(z-56)/69);
  const palaceRidge=Math.hypot((x-21)/18,(z-114)/29);
  return Math.min(islandEdge,palaceRidge);
}
function terrain(x,z) {
  const shore=coastDistance(x,z);
  const coast=shore + Math.sin(x*.17+z*.13)*.042 + Math.sin(z*.31)*.024;
  const riverX=-23+Math.sin(z*.075)*4;
  const inRiver=z<38 && Math.abs(x-riverX)<2.9;
  const inHarbour=z>70 && z<96 && ((x>6&&x<17)||(x>25&&x<41));
  if (coast>1 || inRiver || inHarbour) return 'water';
  return coast>.86 || Math.abs(x-riverX)<7 && z<40 ? 'sand' : 'grass';
}
function ramp(value, start, end) {
  return Math.max(0,Math.min(1,(value-start)/(end-start)));
}
function heightAtTile(x,z) {
  const coast=coastDistance(x,z);
  const inland=1-ramp(coast,.73,.96);
  const grove=3.2*ramp(z,25,42)*(1-ramp(z,58,70));
  const palace=5.5*ramp(z,95,108);
  const west=ramp(-x,12,33)*ramp(z,32,61)*(1-ramp(z,95,116));
  return Math.round((palace*(1-ramp(coast,.76,1))+(grove+5.8*west)*inland)*4)/4;
}
function groundHeight(x,z) {
  const tx=Math.floor(x/tileSize)*tileSize+tileSize/2;
  const tz=Math.floor(z/tileSize)*tileSize+tileSize/2;
  if(Math.abs(x-21)<2.3 && z>=70 && z<=96) return .13;
  return terrain(tx,tz)==='water' ? -.29 : heightAtTile(tx,tz);
}
function shiftObject(object,offset) {
  return {...object,at:plus(object.at,offset),lo:plus(object.lo,offset),hi:plus(object.hi,offset)};
}
function makeObjectGroups() {
  const groups=new Map();
  for(let i=0;i<scenes.length;i++) {
    const place=stops[i];
    const w=world();
    const person=w.person;
    w.person=(x,z,colour,size)=>{
      if(colour!=='gold' && !(i===0 && colour==='dark')) person(x,z,colour,size);
    };
    scenes[i][5](w);
    for(const object of w.objects) {
      if(object.radius[0]>=40 || object.radius[2]>=40 ||
         (object.at[2]>=36 && object.radius[0]>5) ||
         (object.radius[0]>4 && object.radius[2]>4 && object.at[1]<0)) continue;
      const padHeight=i===2 ? 3.25 : i===4 ? 5.5 : 0;
      const shifted=shiftObject(object,[place.x,padHeight,place.z]);
      for(let z=Math.floor(shifted.lo[2]/chunkSize);z<=Math.floor(shifted.hi[2]/chunkSize);z++) {
        for(let x=Math.floor(shifted.lo[0]/chunkSize);x<=Math.floor(shifted.hi[0]/chunkSize);x++) {
          const key=x+','+z;
          if(!groups.has(key)) groups.set(key,[]);
          groups.get(key).push(shifted);
        }
      }
    }
  }
  return groups;
}

function makeTerrain(cx,cz) {
  const ground=world();
  for(let j=0;j<chunkSize;j+=tileSize) for(let i=0;i<chunkSize;i+=tileSize) {
    const x=cx*chunkSize+i+tileSize/2,z=cz*chunkSize+j+tileSize/2;
    const kind=terrain(x,z);
    if(kind==='water') continue;
    const elevation=heightAtTile(x,z);
    const thickness=elevation+.58;
    const palaceCourt=Math.abs(x-21)<7.5 && z>=110 && z<=130;
    const material=palaceCourt?'stone':onTrail(x,z)?'sand':kind;
    ground.box(x,elevation-thickness/2,z,tileSize,thickness,tileSize,material);
  }
  return ground.objects;
}

function createIsland() {
  const groups=makeObjectGroups();
  let chunks=new Map(), staticObjects=[], bounds=[], currentKey='';
  const water=world();
  water.box(-7,-.5,56,320,.42,320,'water');
  const hills=world();
  for(const [x,z,rx,ry,rz] of [[-31,71,12,9,27],[-28,96,12,11,19],[-41,42,7,4,14],[1,118,11,7,9]]) {
    hills.egg(x,-.8,z,rx,ry,rz,'leaf');
  }
  function load(x,z) {
    const cx=Math.floor(x/chunkSize),cz=Math.floor(z/chunkSize);
    const here=cx+','+cz;
    if(here===currentKey)return;
    const next=new Map();
    bounds=[];
    const nearby=new Set([...water.objects,...hills.objects]);
    for(let j=cz-activeRadius;j<=cz+activeRadius;j++) for(let i=cx-activeRadius;i<=cx+activeRadius;i++) {
      const key=i+','+j;
      const objects=chunks.get(key) ?? [...makeTerrain(i,j),...(groups.get(key)??[])];
      next.set(key,objects);
      bounds.push([i,j]);
      for(const object of objects) nearby.add(object);
    }
    staticObjects=[...nearby];
    chunks=next;
    currentKey=here;
  }
  return {load, get objects(){return staticObjects;}, get bounds(){return bounds;}};
}

const mainView=document.querySelector('#view');
const map=document.querySelector('#map');
const message=document.querySelector('#place');
const context=mainView.getContext('2d');
const mapContext=map.getContext('2d');
const island=createIsland();
const traveller={...stops[0], yaw:stops[0].look};

function nearestStop() {
  return stops.reduce((best,stop)=>Math.hypot(traveller.x-stop.x,traveller.z-stop.z)<Math.hypot(traveller.x-best.x,traveller.z-best.z)?stop:best);
}
function drawView() {
  island.load(traveller.x,traveller.z);
  const hero=world();
  hero.person(traveller.x,traveller.z,'gold');
  const elevation=groundHeight(traveller.x,traveller.z);
  const figures=hero.objects.map(object=>shiftObject(object,[0,elevation,0]));
  const objects=[...island.objects,...figures];
  const heading=[Math.sin(traveller.yaw),0,Math.cos(traveller.yaw)];
  const camera=plus([traveller.x,2.43+elevation,traveller.z],scale(heading,-4.9));
  camera[1]=Math.max(camera[1],groundHeight(camera[0],camera[2])+1.15);
  const forward=unit(plus(heading,[0,-.105,0]));
  const right=unit(cross([0,1,0],forward)),up=cross(forward,right);
  const size=mainView.width, frame=context.createImageData(size,size);
  for(let py=0;py<size;py++) for(let px=0;px<size;px++) {
    const u=(px+.5-size/2)/(size*.86),v=(size/2-py-.5)/(size*.86);
    const ray=unit(plus(forward,plus(scale(right,u),scale(up,v))));
    let distance=85,closest;
    for(const object of objects) {
      const hitDistance=hit(object,camera,ray,distance);
      if(hitDistance<distance){distance=hitDistance;closest=object;}
    }
    const haze=Math.max(0,Math.min(1,ray[1]*2+.22));
    const sky=[184-haze*77,209-haze*48,206-haze*22];
    let rgb=sky;
    if(closest) {
      const point=plus(camera,scale(ray,distance)),normal=normalAt(closest,point);
      const facing=Math.max(0,dot(normal,sunlight));
      const lifted=plus(point,scale(normal,.008));
      const shadow=facing>0 && objects.some(object=>object!==closest && hit(object,lifted,sunlight,38)<38);
      let light=.57+(shadow?0:facing*.49);
      if(closest.material==='water') light*=.94+.07*Math.max(0,Math.sin(point[0]*10+point[2]*5))**10;
      if(closest.material==='stone'||closest.material==='sand') light*=.92+.07*Math.sin(Math.floor(point[0]*3)*57+Math.floor(point[2]*3)*17);
      const fog=Math.max(0,Math.min(.72,(distance-16)*.016));
      rgb=pigments[closest.material].map((c,i)=>c*light*(1-fog)+sky[i]*fog);
    }
    const index=(py*size+px)*4;
    frame.data.set([...rgb,255],index);
  }
  context.putImageData(frame,0,0);
  const near=nearestStop();
  message.textContent=Math.hypot(traveller.x-near.x,traveller.z-near.z)<8 ? near.name : 'On the road to Scheria';
  document.querySelector('#elevation').textContent='Elevation '+elevation.toFixed(2)+' · '+island.bounds.length+' nearby chunks';
  drawMap();
}
function mapPoint(x,z) {
  const b=mapBounds;
  return [(x-b.left)/(b.right-b.left)*map.width,(b.top-z)/(b.top-b.bottom)*map.height];
}
function drawMap() {
  const c=mapContext, b=mapBounds;
  c.fillStyle='#22485a';c.fillRect(0,0,map.width,map.height);
  c.fillStyle='#7c9476';
  for(let z=-24;z<b.top;z+=tileSize) for(let x=-68;x<b.right;x+=tileSize) {
    if(terrain(x+2,z+2)==='water')continue;
    const shade=Math.min(4,Math.floor(heightAtTile(x+2,z+2)/1.25));
    c.fillStyle=['#77947b','#8a9c7c','#a0a584','#b9b28e','#cec39d'][shade];
    const [px,py]=mapPoint(x,z+tileSize),[endX,endY]=mapPoint(x+tileSize,z);
    c.fillRect(px,py,endX-px+.3,endY-py+.3);
  }
  c.strokeStyle='#d5e7be66'; c.lineWidth=.7;
  for(const [x,z] of island.bounds) {
    const [px,py]=mapPoint(x*chunkSize,(z+1)*chunkSize),[qx,qy]=mapPoint((x+1)*chunkSize,z*chunkSize);
    c.strokeRect(px,py,qx-px,qy-py);
  }
  c.beginPath();
  route.forEach((stop,i)=>{
    const point=mapPoint(stop.x,stop.z);
    if(i===0)c.moveTo(...point);else c.lineTo(...point);
  });
  c.setLineDash([2,4]);c.strokeStyle='#fff0bd';c.lineWidth=1.5;c.stroke();c.setLineDash([]);
  c.textAlign='center';c.textBaseline='middle';c.font='bold 10px system-ui';
  stops.forEach((stop,i)=>{
    const [x,y]=mapPoint(stop.x,stop.z);
    c.fillStyle='#213648'; c.beginPath(); c.arc(x,y,7,0,Math.PI*2);c.fill();
    c.fillStyle='#fff0bd';c.fillText(String(i+1),x,y+.5);
  });
  const [x,y]=mapPoint(traveller.x,traveller.z);
  c.strokeStyle='#fff9df';c.lineWidth=2;c.beginPath();c.arc(x,y,10,0,Math.PI*2);c.stroke();
  c.beginPath();c.moveTo(x+Math.sin(traveller.yaw)*10,y-Math.cos(traveller.yaw)*10);
  c.lineTo(x+Math.sin(traveller.yaw)*18,y-Math.cos(traveller.yaw)*18);c.stroke();
}

function landAt(x,z) {
  return (Math.abs(x-21)<2.3 && z>=70 && z<=96) ||
    terrain(Math.floor(x/tileSize)*tileSize+2,Math.floor(z/tileSize)*tileSize+2)!=='water';
}
let queued=false;
function refresh() {
  if(queued)return;
  queued=true;
  requestAnimationFrame(()=>{queued=false;drawView();});
}
function act(action) {
  if(action==='left'||action==='right') traveller.yaw+=(action==='left'?-1:1)*Math.PI/7;
  else {
    const step=action==='forward'?1.8:-1.8;
    const x=traveller.x+Math.sin(traveller.yaw)*step,z=traveller.z+Math.cos(traveller.yaw)*step;
    if(landAt(x,z)){traveller.x=x;traveller.z=z;}
  }
  refresh();
}
document.querySelectorAll('[data-action]').forEach(el=>el.addEventListener('click',()=>act(el.dataset.action)));
document.querySelectorAll('[data-stop]').forEach(el=>el.addEventListener('click',()=>{
  const stop=stops[Number(el.dataset.stop)];
  Object.assign(traveller,{x:stop.x,z:stop.z,yaw:stop.look});refresh();
}));
const keys={ArrowUp:'forward',w:'forward',ArrowDown:'back',s:'back',ArrowLeft:'left',a:'left',ArrowRight:'right',d:'right'};
document.addEventListener('keydown',e=>{
  if(!keys[e.key]||e.metaKey||e.ctrlKey||e.altKey)return;
  e.preventDefault();act(keys[e.key]);
});
refresh();
