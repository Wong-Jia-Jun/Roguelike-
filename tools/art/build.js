// Renders every drawing to assets/sprites: node tools/art/build.js [name,name]   (needs playwright)
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const { svg } = require('./ink'), f = require('./figures'), sc = require('./scenes');
const out = path.join(__dirname, '../../assets/sprites'); fs.mkdirSync(out, { recursive: true });
const only = process.argv[2];
const jobs = []; const add = (name, w, h, body, o) => { if (!only || only.split(',').some((o) => name.includes(o))) jobs.push({ name, w, h, body: body.replace(/\|[^|<>]*\|/g, ''), o }); };
for (const c in f.CLASSES) for (const r in f.RACES) add(`${c}_${r}`, 384, 416, f.crew(c, r), { vb: '-26 -20 384 416' });
for (const k in f.FOES) add(k, 384, 416, f.FOES[k](), { vb: '-32 -20 384 416' });
for (const k in f.PROPS) add(k, 384, 416, f.PROPS[k](), { vb: '-32 -20 384 416' });
for (const k in f.BOSS) add(k, 680, 680, f.BOSS[k](), { vb: '-10 -50 680 680', rough: 9 });
for (const k in sc.TILES) add(k, 264, 200, sc.TILES[k](), { rough: 5 });
for (const k in sc.ICONS) add(k, 128, 128, sc.ICONS[k](), { rough: 4, vb: '-4 -4 136 136' });
for (const k of ['title', 'map', 'bg_0', 'bg_1', 'bg_2']) add(k, 1920, 1080, sc.SCENES[k](), { rough: 10, scene: k, vb: '24 14 1872 1053' });
for (const k in sc.FX) { const big = k === 'fx_rune' ? 256 : 128; add(k, big, big, sc.FX[k](), { rough: 4, vb: '-4 -4 136 136' }); }
(async () => {
  const b = await chromium.launch();
  const work = async () => { const p = await b.newPage(); let j; while ((j = jobs.shift())) {
    let s = svg(j.w, j.h, j.body, j.o);
    if (j.o.scene) s = s.replace('</defs>', sc.SCENES.defs + '</defs>').replace('</svg>', sc.SCENES.over[j.o.scene] + '</svg>');
    await p.setViewportSize({ width: j.w, height: j.h });
    await p.setContent(`<style>body{margin:0;overflow:hidden}svg{display:block}</style>${s}`);
    await p.screenshot(j.o.scene ? { path: `${out}/${j.name}.jpg`, type: 'jpeg', quality: 86 } : { path: `${out}/${j.name}.png`, omitBackground: true });
  } };
  await Promise.all([work(), work(), work(), work()]); await b.close();
})();
