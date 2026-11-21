import { deflateSync, crc32 } from 'node:zlib';
import { world, hit, normalAt, sunlight, pigments, unit, cross, dot, plus, sub, scale } from '../scheria-geometry.js';

Object.assign(pigments,{
  pitch:[112,87,63],
  terracotta:[172,83,55],
  enamel:[54,111,152],
  silver:[200,211,210],
  paleGold:[231,176,77]
});
const dog = (w,material)=>{
  w.box(0,.14,0,1.63,.28,1.01,'stone');
  w.box(0,.31,0,1.48,.10,.94,'bronze');
  w.egg(-.11,.68,.035,.51,.31,.33,material);
  w.egg(-.38,.55,.12,.24,.24,.25,material);
  w.egg(.27,.82,.02,.23,.37,.23,material);
  w.egg(.47,1.12,-.01,.29,.22,.18,material);
  w.egg(.67,1.067,-.015,.18,.12,.14,material);
  w.egg(.39,1.36,.1,.079,.20,.065,material);
  w.egg(.37,1.34,-.12,.068,.18,.061,material);
  w.egg(.48,1.17,-.143,.039,.033,.025,'pitch');
  for(const z of [-.18,.19]){
    w.box(.29,.48,z,.11,.40,.095,material);
    w.egg(.39,.325,z,.18,.08,.10,material);
  }
  w.egg(-.62,.69,-.05,.12,.22,.14,material);
};
const subjects = [
  {name:'goldDog',tall:1.76,wide:2.05,yaw:.53,build:w=>dog(w,'paleGold')},
  {name:'silverDog',tall:1.76,wide:2.05,yaw:-.53,build:w=>dog(w,'silver')},
  {name:'athena',tall:1.84,wide:1.37,yaw:.1,build:w=>{
    w.person(0,0,'white',.87);
    w.egg(.38,.79,-.24,.19,.26,.17,'terracotta');
    w.box(.38,1.011,-.24,.165,.10,.15,'terracotta');
    w.egg(.38,1.07,-.24,.12,.04,.106,'terracotta');
    w.egg(.38,1.085,-.24,.074,.019,.06,'pitch');
    w.egg(.55,.82,-.24,.059,.12,.054,'terracotta');
  }},
  {name:'rigging',tall:1.45,wide:2.33,yaw:.29,build:w=>{
    w.box(-.65,.44,0,.10,.89,.17,'wood');w.box(.73,.44,0,.10,.89,.17,'wood');
    w.box(.04,.81,0,1.65,.12,.20,'wood');
    for(let i=0;i<5;i++){
      const x=-.53+i*.28;
      w.box(x,.58,-.13,.045,1.05,.05,'bronze');
      w.box(x,.168,-.14,.128,.31,.066,'white');
    }
    w.egg(-.50,.09,-.31,.26,.085,.20,'gold');
    w.egg(-.50,.169,-.31,.119,.023,.096,'pitch');
    w.egg(.53,.26,-.3,.15,.26,.16,'terracotta');
    w.box(.53,.49,-.3,.126,.07,.128,'terracotta');
  }},
  {name:'beachedShip',tall:2.4,wide:5.25,yaw:.31,build:w=>{
    w.egg(0,.65,0,2.36,.54,.67,'wood');
    w.egg(-.02,.84,-.10,2.31,.32,.62,'terracotta');
    w.box(0,1.02,-.62,3.59,.10,.112,'paleGold');
    w.egg(2.02,1.03,-.04,.42,.43,.27,'wood');
    w.egg(2.08,1.21,-.249,.172,.092,.043,'white');
    w.egg(2.10,1.22,-.286,.051,.052,.026,'pitch');
    w.box(-.32,1.54,.06,.074,1.03,.11,'wood');
    w.box(-.30,1.83,.05,1.79,.084,.095,'wood');
    w.box(-.3,1.75,.03,1.43,.105,.14,'white');
    for(let i=0;i<6;i++){
      const x=-1.35+i*.52;
      w.box(x,.94,-.67,.061,.06,.90,'wood');
      w.box(x,.936,-1.11,.139,.052,.19,'stone');
    }
    for(const x of [-1.4,1.1])w.box(x,.19,.03,.172,.32,1.13,'pitch');
  }},
  {name:'ridge', tall:9, wide:28, yaw:0, haze:.49, build:w=>{
    w.egg(-8.3,-2.45,4.4,8.0,6.2,5.3,'rock');
    w.egg(-1.9,-2.25,6.0,9.3,8.1,5.8,'rock');
    w.egg(6.9,-2.0,3.8,8.5,6.65,4.7,'rock');
    w.egg(.7,-2.38,.8,9.1,5.9,4.4,'leaf');
  }},
  {name:'olive', tall:3.8, wide:3.2, yaw:-.4, build:w=>w.tree(0,0,1.15)},
  {name:'poplar', tall:4.9, wide:2.05, yaw:.10, build:w=>w.tree(0,0,1,true)},
  {name:'boat', tall:2.7, wide:4.6, yaw:-.9, build:w=>w.boat(0,0)},
  {name:'rock', tall:.82, wide:1.35, yaw:.35, build:w=>{
    w.egg(-.17,.12,0,.38,.24,.32,'rock');
    w.egg(.24,.14,.07,.25,.19,.28,'stone');
  }},
  {name:'reeds', tall:1.15, wide:1, yaw:.08, build:w=>{
    for(let i=0;i<7;i++){
      const x=(i-3)*.11, z=(i%3)*.07;
      const h=.38+(i*7)%5*.13;
      w.box(x,h*.5,z,.033,h,.033,i%2?'olive':'leaf');
      w.egg(x,h,z,.037,.08,.03,'wood');
    }
  }},
  {name:'well', tall:2.2, wide:2.7, yaw:-.54, build:w=>{
    for(let i=0;i<15;i++){
      const a=i*Math.PI*2/15;
      w.box(Math.cos(a)*.73,.32,Math.sin(a)*.73,.33,.62,.33,i%3?'stone':'rock');
    }
    w.egg(0,.08,0,.65,.08,.65,'water');
    w.box(-.75,.93,0,.12,1.86,.15,'wood');
    w.box(.75,.93,0,.12,1.86,.15,'wood');
    w.box(0,1.86,0,1.7,.14,.17,'wood');
    w.box(0,1.25,0,.045,.95,.045,'bronze');
  }},
  {name:'nausicaa', tall:1.8, wide:1.18, yaw:1.20, build:w=>w.person(0,0,'white')},
  ...Array.from({length:8},(_,i)=>({name:'hero'+i,tall:1.9,wide:1.32,yaw:i*Math.PI/4,build:w=>w.person(0,0,'gold')}))
];

function chunk(label,data) {
  const header=Buffer.alloc(8), tail=Buffer.alloc(4);
  header.writeUInt32BE(data.length);
  header.write(label,4);
  tail.writeUInt32BE(crc32(Buffer.concat([header.subarray(4),data])));
  return Buffer.concat([header,data,tail]);
}
function render({tall,wide,yaw,build,haze=0}) {
  const w=world();
  build(w);
  const height=58, width=Math.round(height*wide/tall), stride=width*4+1;
  const raw=Buffer.alloc(height*stride);
  const ray=unit([-Math.sin(yaw),-.14,Math.cos(yaw)]);
  const right=unit(cross([0,1,0],ray)), up=cross(ray,right);
  const origin=sub([0,tall*.49,0],scale(ray,10));
  for(let y=0;y<height;y++)for(let x=0;x<width;x++){
    const start=plus(origin,plus(scale(right,(x+.5-width/2)*tall/height),scale(up,(height-y-.5-height/2)*tall/height)));
    let best=20, item;
    for(const part of w.objects) {
      const distance=hit(part,start,ray,best);
      if(distance<best){best=distance;item=part;}
    }
    if(!item) continue;
    const surface=plus(start,scale(ray,best)),normal=normalAt(item,surface);
    const direction=Math.max(0,dot(normal,sunlight));
    const lifted=plus(surface,scale(normal,.004));
    const shadow=w.objects.some(other=>other!==item&&hit(other,lifted,sunlight,15)<15);
    const shade=.54+(shadow?0:Math.round(direction*6)/6*.51);
    const texture=1+(Math.sin(x*133+y*37)*.021);
    const colour=pigments[item.material];
    const p=y*stride+x*4+1;
    const horizon=[158,181,174];
    for(let i=0;i<3;i++) raw[p+i]=Math.min(255,Math.round(colour[i]*shade*texture*(1-haze)+horizon[i]*haze));
    raw[p+3]=255;
  }
  return encode(width,height,raw);
}
function encode(width,height,raw) {
  const meta=Buffer.alloc(13);
  meta.writeUInt32BE(width); meta.writeUInt32BE(height,4); meta[8]=8; meta[9]=6;
  return Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',meta),chunk('IDAT',deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]);
}
const base=new URL('resources/drawables/',import.meta.url);
const entries=['    <bitmap id="LauncherIcon" filename="icon.png"/>'];
for(const subject of subjects) {
  const id=subject.name[0].toUpperCase()+subject.name.slice(1);
  const name=subject.name+'.png';
  await Bun.write(new URL(name,base), render(subject));
  entries.push('    <bitmap id="'+id+'" filename="'+name+'"/>');
}
// Draw at the scenery buffer's native resolution. Quantise with an ordered
// dither before the SDK and the panel have to round the gradient.
const skySize=233, skyStride=skySize*4+1;
const skyData=Buffer.alloc(skySize*skyStride);
const threshold=[
  [0,32,8,40,2,34,10,42],[48,16,56,24,50,18,58,26],
  [12,44,4,36,14,46,6,38],[60,28,52,20,62,30,54,22],
  [3,35,11,43,1,33,9,41],[51,19,59,27,49,17,57,25],
  [15,47,7,39,13,45,5,37],[63,31,55,23,61,29,53,21]
];
for(let y=0;y<skySize;y++)for(let x=0;x<skySize;x++){
  const v=y/(skySize-1), sky=v<.37, t=sky?v/.37:(v-.37)/.63;
  const blend=sky?Math.pow(t,1.35):Math.pow(t,.82);
  const top=sky?[102,154,180]:[75,142,151];
  const bottom=sky?[190,211,205]:[36,101,121];
  const block=Math.imul((x>>3)+467,0x21f0aaad)^Math.imul((y>>3)+233,0x735a2d97);
  const d=(threshold[(y+(block>>>13))&7][(x+(block>>>19))&7]+.5)/64;
  const p=y*skyStride+x*4+1;
  for(let i=0;i<3;i++){
    const max=i===1?63:31;
    const light=top[i]+(bottom[i]-top[i])*blend;
    const level=Math.floor(light*max/255+d);
    skyData[p+i]=Math.round(level*255/max);
  }
  skyData[p+3]=255;
}
await Bun.write(new URL('sky.png',base),encode(skySize,skySize,skyData));
entries.push('    <bitmap id="Sky" filename="sky.png" automaticPalette="false"/>');
await Bun.write(new URL('drawables.xml',base),'<drawables>\n'+entries.join('\n')+'\n</drawables>\n');
