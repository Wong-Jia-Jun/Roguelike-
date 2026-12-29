// Quick contact sheet for eyeballing: node tools/art/sheet.js out.png
const { chromium } = require('playwright'); const { svg } = require('./ink'); const f = require('./figures');
(async () => {
  const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 1500, height: 1500 } });
  let h = '';
  Object.keys(f.RACES).forEach((r, i) => { h += svg(320, 384, f.crew(Object.keys(f.CLASSES)[i % 4], r)); });
  h += svg(320, 384, f.crew('knight', 'goblin')) + svg(320, 384, f.crew('cleric', 'orc'));
  for (const g of [f.FOES, f.PROPS]) for (const k in g) h += svg(320, 384, g[k]());
  for (const k in f.BOSS) h += svg(640, 640, f.BOSS[k]()).replace('width="640" height="640"', 'width="370" height="370"');
  // unique ids per svg
  let i = 0; h = h.split('<svg').map((s) => { i++; return s.replace(/id="(c|e)?(\w+)"/g, (m, a, c) => `id="${a || ''}${c}_${i}"`).replace(/url\(#(\w+)\)/g, `url(#$1_${i})`); }).join('<svg');
  await p.setContent(`<style>body{margin:0;background:#4a4148;display:flex;flex-wrap:wrap}svg{width:187px;height:auto}svg[height="370"]{width:370px}</style>${h}`);
  await p.screenshot({ path: process.argv[2] }); await b.close();
})();
