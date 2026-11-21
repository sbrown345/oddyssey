const geometry=(await Bun.file('scheria-geometry.js').text()).replace(/^export .*;$/m,'');
const game=(await Bun.file('island.js').text()).replace(/^import .*;$/m,'');
const page=await Bun.file('island-template.html').text();
await Bun.write('explore-scheria.html',page.replace('/* ISLAND_CODE */',()=>geometry+'\n'+game));
