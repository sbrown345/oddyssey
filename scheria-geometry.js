const plus = (a,b) => a.map((x,i)=>x+b[i]);
const sub = (a,b) => a.map((x,i)=>x-b[i]);
const scale = (a,s) => a.map(x=>x*s);
const dot = (a,b) => a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
const unit = a => scale(a,1/Math.hypot(...a));
const cross = (a,b) => [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const pigments = {
  rock:[144,139,125], stone:[195,164,123], sand:[177,144,107], grass:[123,145,87],
  leaf:[80,113,80], olive:[133,150,90], wood:[104,67,48], water:[49,145,160],
  white:[233,219,184], red:[169,82,58], gold:[222,147,56], skin:[169,107,74],
  blue:[42,86,108], bronze:[150,101,67], dark:[58,45,49]
};
const sunlight = unit([-0.72,0.88,-0.38]);

function world() {
  const objects = [];
  function prop(type, at, dimensions, material) {
    const radius = type === 'box' ? scale(dimensions,.5) : dimensions;
    objects.push({type,at,radius,lo:sub(at,radius),hi:plus(at,radius),material});
  }
  const box = (x,y,z,w,h,l,m) => prop('box',[x,y,z],[w,h,l],m);
  const egg = (x,y,z,w,h,l,m) => prop('egg',[x,y,z],[w,h,l],m);
  function person(x,z,clothes,small=1) {
    const y = h => h*small;
    for (const side of [-1,1]) {
      box(x+side*y(.15),y(.29),z,y(.18),y(.53),y(.21),'skin');
      box(x+side*y(.15),y(.08),z+.10,y(.21),y(.15),y(.37),'dark');
      egg(x+side*y(.38),y(.95),z,.14*small,.34*small,.14*small,'skin');
    }
    egg(x,y(.78),z,y(.36),y(.44),y(.28),clothes);
    egg(x,y(1.33),z,y(.25),y(.28),y(.24),'skin');
    egg(x,y(1.46),z-.09,y(.26),y(.21),y(.23),'dark');
    if (clothes==='gold') {
      egg(x-.08,y(.94),z-.19,y(.34),y(.41),y(.15),'gold');
      egg(x+.2,y(.7),z-.22,y(.14),y(.19),y(.1),'wood');
    }
  }
  function tree(x,z,s=1,poplar=false) {
    box(x,s*.94,z,.28*s,1.9*s,.27*s,'wood');
    for(const [dx,dy,dz,rx,ry,rz] of poplar ?
      [[0,2.9,0,.53,1.78,.5],[.25,2.45,0,.4,1.16,.38]] :
      [[-.46,1.87,.05,.83,.59,.71],[.38,2.19,.18,.75,.58,.78],[.03,2.55,-.23,.69,.57,.67]]) {
      egg(x+dx*s,dy*s,z+dz*s,rx*s,ry*s,rz*s,poplar?'leaf':'olive');
    }
  }
  function wall(x,z,w,h=2.5) {
    box(x,h/2,z,w,h,.53,'stone');
    box(x,h,z,w+.10,.16,.66,'white');
    for(let step=.26;step<w;step+=.7) box(x-w/2+step,h+.24,z,.35,.42,.51,'stone');
  }
  function boat(x,z,s=1) {
    egg(x,0,z,.75*s,.38*s,2*s,'wood');
    egg(x,.15*s,z,.63*s,.19*s,1.72*s,'red');
    box(x,.97*s,z,.10*s,1.99*s,.10*s,'wood');
    box(x,1.37*s,z,.93*s,1.07*s,.14*s,'white');
    box(x,1.89*s,z,1.25*s,.10*s,.14*s,'wood');
  }
  function hills(side) {
    for (let i=0;i<6;i++) egg((i-2.5)*9,-1,37+i%3*6,7+i%2,4+(i*7)%6,7,side);
  }
  return {objects,box,egg,person,tree,wall,boat,hills};
}

const scenes = [
  ['river-mouth','River mouth and olive shelter','Book V',[0,2.35,-5.4],[0,1.02,6],w=>{
    w.box(0,-.44,0,170,.43,140,'water');
    w.box(-7,-.19,6,9,.37,18,'sand');
    w.box(7,-.13,6,9,.25,18,'grass');
    w.box(0,-.19,15,25,.36,12,'grass');
    w.egg(4.5,.04,7,2.2,.44,3.3,'rock');
    w.tree(3.8,7.4,1.42); w.tree(4.43,7.5,1.15);
    for(let i=0;i<13;i++) {
      const side=i%2 ? -1 : 1;
      w.egg(side*(2.4+(i*11%9)*.19),.02,1+i*.95,.35,.19,.48,'rock');
      w.box(side*(2.2+(i*7%5)*.14),.26,1+i*.95,.045,.54,.06,'olive');
    }
    w.person(-2.58,1.1,'dark'); w.hills('rock');
  }],
  ['washing-pools','Nausicaa’s washing pools','Book VI',[4,2.6,-6],[.5,1,5],w=>{
    w.box(0,-.22,5,140,.42,105,'sand');
    w.box(-4,-.19,5,7,.44,30,'water');
    for (const z of [3.1,6]) {
      w.box(-.18,.21,z,.28,.45,2,'stone');
      w.box(1.52,.21,z,.28,.45,2,'stone');
      w.box(.67,.21,z-1,1.9,.45,.3,'stone');
      w.box(.67,.21,z+1,1.9,.45,.3,'stone');
      w.box(.65,.11,z,1.5,.24,1.7,'water');
    }
    w.person(2.7,.75,'gold'); w.person(2.2,4.3,'white'); w.person(-.38,5.5,'red',.93);
    for(let i=0;i<4;i++) w.box(3+i*.62,.016,5.2+i*.54,.44,.04,1.1,i%2?'white':'red');
    w.box(4.8,.74,8,1.25,.43,1.8,'wood');
    for(const dx of [-.7,.7]) for(const dz of [-.56,.56]) w.egg(4.8+dx,.4,8+dz,.15,.44,.44,'dark');
    for(const dx of [-.44,.44]) { w.egg(4.8+dx,.69,9.5,.32,.33,.71,'wood'); w.egg(4.8+dx,1,10.1,.21,.36,.24,'wood'); }
    w.tree(-4,10,1.55); w.tree(3.3,12,1.2); w.tree(7,9,1.6); w.hills('grass');
  }],
  ['athenas-grove','Athena’s grove','Book VI',[-2.65,2.45,-5],[.2,1.28,7],w=>{
    w.box(0,-.28,8,150,.54,120,'grass');
    w.box(2,-.035,8,2.9,.12,40,'sand');
    w.person(-.8,.3,'gold');
    for (const [x,z,s] of [[-3,2,1.22],[-4.1,5,1.29],[-2.7,8,1.11],[-5,11,1.37],[5,11,1.35],[7,16,1.55],[-6,18,1.7]]) w.tree(x,z,s,true);
    for(let i=0;i<14;i++){const a=i*Math.PI/7;w.box(-.9+Math.cos(a)*.73,.33,4.7+Math.sin(a)*.73,.34,.67,.34,'stone');}
    w.egg(-.9,.02,4.7,.63,.06,.63,'water');
    w.box(-1.64,.99,4.7,.12,1.98,.15,'wood'); w.box(-.16,.99,4.7,.12,1.98,.15,'wood');
    w.box(-.9,1.93,4.7,1.56,.14,.14,'wood');
    w.box(2,.68,10,1.2,.45,1.69,'wood');
    for(const dx of [-.61,.61]) for(const dz of [-.55,.55]) w.egg(2+dx,.39,10+dz,.13,.42,.42,'dark');
    w.egg(2,.66,11.4,.46,.34,.72,'wood');
    w.hills('olive');
  }],
  ['twin-harbours','The walled town','Books VI–VII',[.15,2.6,-6.1],[0,1.5,10],w=>{
    w.box(0,-.39,7,200,.36,130,'water');
    w.box(0,-.16,8,5.2,.54,32,'stone');
    for (const x of [-2.52,2.52]) {
      for(let i=0;i<13;i++) w.box(x,.15,-4+i*1.65,.26,.19,1.53,'white');
    }
    for (let i=0;i<17;i++) w.box(0,.111,-5+i*1.33,4.72,.031,1.28,i%3?'sand':'stone');
    w.wall(-5.6,13,8.2,3.18); w.wall(5.6,13,8.2,3.18);
    w.box(0,3.11,12.97,3.2,.65,.9,'stone'); w.box(0,3.47,12.9,3.6,.23,1,'white');
    for(let i=0;i<7;i++){
      const x=(i-3)*2.5, z=17+i%3*2.5;
      const height=3.2+(i%3)*.56;
      w.box(x,height/2,z,1.9,height,2,'white'); w.box(x,height,z,2.14,.3,2.33,'red');
    }
    w.boat(-4.9,3.1,1.04); w.boat(5.2,7.7,1.24); w.boat(-6.3,10,.9);
    w.person(-.95,-.06,'gold'); w.person(.55,4.4,'white',.73);
    w.egg(.81,.65,4.32,.17,.25,.17,'red');
    w.hills('rock');
  }],
  ['aretes-hearth','Arete’s hearth','Book VII',[.1,2.37,-5.9],[0,1.48,8],w=>{
    w.box(0,-.32,7,14,.63,30,'bronze');
    w.box(0,.1,17,14,.26,5,'stone');
    w.box(0,3.55,20,14,7.1,.48,'bronze');
    w.box(0,4.4,19.68,14,.41,.2,'blue');
    w.box(0,6.4,13,14,.55,14,'wood');
    w.box(0,5.97,5.9,14,.49,.49,'bronze');
    for (const z of [8.3, 11.7, 15.1, 18.6]) w.box(0,6.03,z,14,.26,.45,'wood');
    w.box(-7,3.2,12,.62,6.4,14,'bronze'); w.box(7,3.2,12,.62,6.4,14,'bronze');
    w.box(-6.75,4.57,12,.21,.48,14,'blue'); w.box(6.75,4.57,12,.21,.48,14,'blue');
    for(const x of [-4.9,4.9]) for(const z of [5.8,10.4,14.7]) {
      w.box(x,.22,z,1.25,.43,1.14,'stone');
      w.box(x,2.54,z,.76,4.85,.78,'stone');
      w.box(x,4.92,z,1.08,.26,1.08,'gold');
    }
    w.box(0,2.12,19.57,3.1,4.23,.32,'gold');
    w.box(-.04,2.15,19.36,.09,4.15,.1,'bronze');
    for(const x of [-2,2]){
      w.box(x,.38,11,1.3,.75,1.25,'stone');
      w.egg(x,1.05,11,.3,.33,.49,'gold'); w.egg(x,1.35,10.7,.22,.27,.24,'gold');
    }
    w.box(.75,.22,10.6,1.5,.44,1.32,'rock');
    w.egg(.75,.51,10.6,.62,.22,.55,'dark');
    for(const [x,y,z] of [[.49,.73,10.6],[.71,.82,10.67],[.96,.76,10.65]]) w.egg(x,y,z,.17,.31,.15,'gold');
    w.person(-.81,.75,'gold'); w.person(2.15,12.75,'blue'); w.person(-2.5,14.2,'red');
  }]
];

function hit(item, origin, ray, maxDistance) {
  if (item.type === 'egg') {
    let a=0,b=0,c=-1;
    for(let j=0;j<3;j++) {
      const o=(origin[j]-item.at[j])/item.radius[j], d=ray[j]/item.radius[j];
      a+=d*d; b+=o*d; c+=o*o;
    }
    const disc=b*b-a*c;
    if(disc<0) return Infinity;
    let t=(-b-Math.sqrt(disc))/a;
    if(t<.001) t=(-b+Math.sqrt(disc))/a;
    return t>.001 && t<maxDistance ? t : Infinity;
  }
  let near=.001,far=maxDistance;
  for(let j=0;j<3;j++) {
    if(Math.abs(ray[j])<1e-9) {
      if(origin[j]<item.lo[j] || origin[j]>item.hi[j]) return Infinity;
      continue;
    }
    const a=(item.lo[j]-origin[j])/ray[j], b=(item.hi[j]-origin[j])/ray[j];
    near=Math.max(near,Math.min(a,b)); far=Math.min(far,Math.max(a,b));
    if(near>far) return Infinity;
  }
  return (near>.001?near:far)<maxDistance ? (near>.001?near:far) : Infinity;
}
function normalAt(item,p) {
  const d=sub(p,item.at);
  if(item.type==='egg') return unit(d.map((v,i)=>v/item.radius[i]**2));
  let axis=0;
  for(let j=1;j<3;j++) if(Math.abs(d[j]/item.radius[j])>Math.abs(d[axis]/item.radius[axis])) axis=j;
  const n=[0,0,0]; n[axis]=Math.sign(d[axis]); return n;
}

export { plus, sub, scale, dot, unit, cross, pigments, sunlight, world, scenes, hit, normalAt };
