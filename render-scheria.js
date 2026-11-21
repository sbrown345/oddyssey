import { deflateSync, crc32 } from 'node:zlib';
import { mkdir } from 'node:fs/promises';

import { plus, sub, scale, dot, unit, cross, pigments, sunlight, world, scenes, hit, normalAt } from "./scheria-geometry.js";

function png(width,height,raw) {
  function chunk(label,data) {
    const header=Buffer.alloc(8),tail=Buffer.alloc(4);
    header.writeUInt32BE(data.length); header.write(label,4);
    tail.writeUInt32BE(crc32(Buffer.concat([header.subarray(4),data])));
    return Buffer.concat([header,data,tail]);
  }
  const meta=Buffer.alloc(13);
  meta.writeUInt32BE(width); meta.writeUInt32BE(height,4); meta[8]=8; meta[9]=2;
  return Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',meta),chunk('IDAT',deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]);
}
function render(scene, shadows=true) {
  const [, , ,camera,target,build]=scene;
  const w=world(); build(w);
  const forward=unit(sub(target,camera)), right=unit(cross([0,1,0],forward)), up=cross(forward,right);
  const size=360, stride=size*3+1, raw=Buffer.alloc(size*stride);
  for(let py=0;py<size;py++) for(let px=0;px<size;px++) {
    const u=(px+.5-size/2)/(size*.96),v=(size/2-py-.5)/(size*.96);
    const ray=unit(plus(forward,plus(scale(right,u),scale(up,v))));
    let dist=180,closest;
    for(const object of w.objects) {
      const t=hit(object,camera,ray,dist);
      if(t<dist){dist=t;closest=object;}
    }
    const horizon=Math.max(0,Math.min(1,ray[1]*2+.23));
    let rgb=[195-horizon*90,210-horizon*49,202-horizon*16];
    if(closest) {
      const point=plus(camera,scale(ray,dist)), normal=normalAt(closest,point);
      const facing=Math.max(dot(normal,sunlight),0);
      const shadowOrigin=plus(point,scale(normal,.004));
      const covered=shadows && facing>0 && w.objects.some(object=>hit(object,shadowOrigin,sunlight,120)<120);
      const diff=.53+(covered?0:facing*.53);
      let detail=1;
      if(closest.material==='water') {
        const ripple=Math.sin(point[0]*14+Math.sin(point[2]*10)+point[2]*6);
        detail=.95+Math.max(0,ripple)**12*.11;
      }
      if(['stone','sand','bronze','white'].includes(closest.material)) {
        const band=Math.floor((point[1]+.025)*4.2);
        const grout=Math.abs(((point[0]+point[2]+(band%2)*.42)% .88+.88)% .88-.44)<.018 ||
          (Math.abs(normal[1])<.7 && (point[1]*4.2+420)%1<.07);
        detail=grout?.83:.94+Math.sin(Math.floor(point[0]*3)*57+Math.floor(point[2]*3)*17+band)*.055;
      }
      const fog=Math.min(.65,Math.max(0,dist-22)*.016);
      rgb=pigments[closest.material].map((c,i)=>c*diff*detail*(1-fog)+rgb[i]*fog);
    }
    const index=py*stride+1+px*3;
    const vignette=1-Math.min(.18,(u*u+v*v)*.23);
    for(let i=0;i<3;i++) raw[index+i]=Math.min(255,Math.max(0,Math.round(rgb[i]*vignette)));
  }
  return png(size,size,raw);
}
await mkdir('renders',{recursive:true});
for (const scene of scenes) {
  await Bun.write('renders/'+scene[0]+'.png',render(scene));
}
await Bun.write('renders/twin-harbours-no-shadows.png',render(scenes[3],false));

const picture = async name => 'data:image/png;base64,' + Buffer.from(await Bun.file('renders/'+name+'.png').arrayBuffer()).toString('base64');
const cards = await Promise.all(scenes.map(async ([id,title,book]) =>
  `<figure><img src="${await picture(id)}" alt="3D render of ${title}"><figcaption><strong>${title}</strong> <span>${book}</span></figcaption></figure>`));
const comparison = await picture('twin-harbours-no-shadows');
await Bun.write('scheria-renders.html',`<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Scheria · 3D scene renders</title><style>
body{margin:0;color:var(--foreground,CanvasText);color-scheme:light dark;font:15px/1.45 system-ui,sans-serif}
main{max-width:900px;margin:auto}h1{font:600 clamp(2.4rem,7vw,4rem)/1 Georgia,serif;margin:.4em 0 .18em}
p{margin:.4em 0 1em;max-width:54ch}.scenes{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}
figure{margin:0}img{display:block;width:100%;border-radius:8px}figcaption{padding:5px 0 9px}
span{display:block;font-size:.82em}details{margin-top:12px;padding-bottom:15px}summary{cursor:pointer}.comparison{max-width:350px;margin-top:10px}
</style><main><h1>Daylight on Scheria</h1><p>Five 3D renders from Books V–VII of Homer’s <em>Odyssey</em>. Each scene uses the same directional sun. The shadows come from the geometry.</p><div class="scenes">${cards.join('')}</div>
<details><summary>See the harbour with cast shadows disabled</summary><img class="comparison" src="${comparison}" alt="Twin harbours with cast shadows disabled"></details></main></html>`);
