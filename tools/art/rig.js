// Cuts the figures into moving parts: node tools/art/rig.js [name]
// Writes one sheet per figure to assets/rigs and where every part sits to scripts/rig_data.gd.
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const { svg, look } = require('./ink'), f = require('./figures');
const out = path.join(__dirname, '../../assets/rigs'), data = path.join(__dirname, '../../scripts/rig_data.gd'); fs.mkdirSync(out, { recursive: true });
const K = 0.75, PAD = 8; // sheet pixels per drawing unit; room between parts so mipmaps do not bleed
const jobs = [];
const cut = (s) => { const b = s.split(/\|([^|<>]+)\|/), o = []; for (let i = 1; i < b.length; i += 2) { const [name, x, y] = b[i].split(' '); o.push({ name, x: +x, y: +y, body: b[i + 1] }); } return o; };
const add = (id, make, vb, lid, rough) => {
  const parts = cut(make()).filter((p) => p.body.trim() || p.name === 'head');
  if (lid) { look.lid = lid; const shut = cut(make()); look.lid = null; const bare = (t) => t.replace(/(id="|url\(#)[ce]\d+/g, '$1'); for (const p of parts.slice()) { const q = shut.find((z) => z.name === p.name); if (q && bare(q.body) !== bare(p.body)) parts.push({ ...q, name: p.name + '_shut' }); } }
  jobs.push({ id, parts, vb, rough });
};
for (const c in f.CLASSES) { add(c, f.CREW_PARTS[c], [-60, -20, 440, 416]); for (const r in f.RACES) add(`${c}_${r}`, () => f.crewHead(c, r), [-60, -20, 440, 416], f.RACES[r].skin); }
for (const k in f.FOES) add(k, f.FOES[k], [-32, -20, 384, 416], f.LIDS[k]);
for (const k in f.BOSS) add(k, f.BOSS[k], [-10, -50, 680, 680], f.LIDS[k], 9);
for (const k of ['coffin', 'stone', 'totem']) add(k, f.PROPS[k], [-32, -20, 384, 416]);
(async () => {
  const b = await chromium.launch(), res = {};
  const work = async () => { const p = await b.newPage(); let j; while ((j = jobs.shift())) {
    const [vx, vy, vw, vh] = j.vb, k = vw > 600 ? 0.6 : K;
    const list = j.parts.filter((q) => q.body.trim()).map((q) => svg(Math.round(vw * k), Math.round(vh * k), `<rect x="${vx}" y="${vy}" width="${vw}" height="${vh}" fill="none"/>` + q.body, // so the filter covers the lot
      { vb: j.vb.join(' '), rough: j.rough }));
    const r = await p.evaluate(async ([list, PAD]) => {
      const got = [];
      for (const s of list) {
        const im = new Image(); im.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(s); await im.decode();
        const c = Object.assign(document.createElement('canvas'), { width: im.width, height: im.height }), g = c.getContext('2d'); g.drawImage(im, 0, 0);
        const d = g.getImageData(0, 0, c.width, c.height).data; let x0 = 1e9, y0 = 1e9, x1 = -1, y1 = -1;
        for (let y = 0; y < c.height; y++) for (let x = 0; x < c.width; x++) if (d[(y * c.width + x) * 4 + 3] > 8) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
        got.push({ c, x: x0, y: y0, w: x1 - x0 + 1, h: y1 - y0 + 1 });
      }
      const order = got.map((_, i) => i).sort((a, b) => got[b].h - got[a].h), W = Math.max(512, ...got.map((q) => q.w + 2 * PAD)); let x = PAD, y = PAD, row = 0, right = 0;
      for (const i of order) { const q = got[i]; if (x + q.w + PAD > W) { x = PAD; y += row + PAD; row = 0; } q.sx = x; q.sy = y; x += q.w + PAD; right = Math.max(right, x); row = Math.max(row, q.h); }
      const m = Object.assign(document.createElement('canvas'), { width: right, height: y + row + PAD }), g = m.getContext('2d'); for (const q of got) g.drawImage(q.c, q.x, q.y, q.w, q.h, q.sx, q.sy, q.w, q.h);
      return { url: m.toDataURL('image/png'), at: got.map(({ x, y, w, h, sx, sy }) => ({ x, y, w, h, sx, sy })) };
    }, [list, PAD]);
    fs.writeFileSync(`${out}/${j.id}.png`, Buffer.from(r.url.split(',')[1], 'base64'));
    let i = 0; res[j.id] = { k, parts: j.parts.map((q) => { if (!q.body.trim()) return [q.name, q.x, q.y]; const a = r.at[i++], n = (v) => +v.toFixed(1); return [q.name, q.x, q.y, a.sx, a.sy, a.w, a.h, n(vx + a.x / k), n(vy + a.y / k)]; }) };
  } };
  await Promise.all([work(), work(), work(), work()]); await b.close();
  const rows = Object.keys(res).sort().map((id) => `\t"${id}": {k = ${res[id].k}, parts = ${JSON.stringify(res[id].parts)}},`);
  fs.writeFileSync(data, `class_name RigData\nextends RefCounted\n## Made by tools/art/rig.js. Do not edit.\n## Each part: name, the point it turns about (x, y), its place on the sheet (x, y, w, h), and its top left corner in the drawing.\n\nconst DATA := {\n${rows.join('\n')}\n}\n`);
})();
