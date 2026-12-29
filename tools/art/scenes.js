const { S, L, F, M, T, el, eye, mix, INK } = require('./ink');
const f = require('./figures');
const rng = (s) => () => ((s = (s * 16807) % 2147483647) / 2147483647);
// ---------------------------------------------------------------- isometric tiles: 264 x 200, top face 232 x 116 centred at (132, 66)
const top = 'M132,8L248,66L132,124L16,66Z';
const slab = (c) => S('M16,66L132,124L248,66v44L132,168L16,110Z', mix(c, 0.55), { w: 5, sh: [-116, 0], dark: mix(c, 0.3) }) + S(top, c, { w: 5, sh: [-4, -3] });
const crack = (r) => { const x = 60 + r() * 130, y = 50 + r() * 34; return L(`M${x},${y}l${14 + r() * 14},${r() * 12 - 4}l${r() * 14},${8 + r() * 6}M${x + 14},${y + 4}l${-8},${10}`, 3, 'rgba(18,13,18,.6)'); };
const floor = (c, k) => { const r = rng(k * 991 + 7); let g = slab(c);
  if (k === 1) g += L('M74,37L190,95', 4) + crack(r); if (k === 2) g += L('M190,37L74,95M103,80L161,109', 4); if (k === 0) g += crack(r) + crack(r);
  for (let i = 0; i < 9; i++) { const x = 60 + r() * 144, y = 44 + r() * 44; g += F(el(x, y, 2 + r() * 3, 1.5 + r() * 2), i % 2 ? 'rgba(255,240,210,.16)' : 'rgba(18,13,18,.4)'); } return g; };
const TILES = {};
[['#8a7c6e'], ['#66797a'], ['#75647a']].forEach(([c], z) => { for (let k = 0; k < 3; k++) TILES[`floor_${z}_${k}`] = () => floor(k === 1 ? mix(c, 0.93) : c, k); });
TILES.water = () => S('M16,66L132,124L248,66v44L132,168L16,110Z', '#1d3c42', { w: 5 }) + S('M132,18L236,70L132,122L28,70Z', '#2f7f86', { w: 5, dark: '#1d5058', sh: [6, 5] }) + L('M84,64q14,-8 28,0t28,0M124,88q14,-8 28,0t28,0M130,46q10,-6 22,0', 4, '#8fd0c8') + L('M66,76q8,-5 16,0M176,62q8,-5 16,0', 3, '#d9f0e4');
TILES.pit = () => S('M16,66L132,124L248,66v44L132,168L16,110Z', '#3a3035', { w: 5 }) + S(top, '#5a4d50', { w: 5, sh: [0, 0] }) + F('M132,20L226,66L132,113L38,66Z') + F('M132,20L226,66l-10,5L132,32L48,71l-10,-5Z', '#40343c') + L('M70,60l10,16M106,42l6,18M160,42l-6,16M196,58l-10,16', 4, '#2a2028') + F(el(118, 84, 4, 3) + el(134, 84, 4, 3), '#e0c04b');

// ---------------------------------------------------------------- backdrops: 1920 x 1080
const arch = (x, y, w, h, c, inside) => S(`M${x},${y + h}V${y + w / 2}q0,${-w / 2} ${w / 2},${-w / 2}q${w / 2},0 ${w / 2},${w / 2}V${y + h}Z`, c, { w: 14, sh: [-w, 0], dark: mix(c, 0.45) }) + (inside || '');
const candle = (x, y, s = 1) => T(`translate(${x} ${y}) scale(${s})`, `<circle cx="0" cy="-60" r="150" fill="url(#glow)"/>` + S('M-14,0v-44h28v44Z', '#efe2bd', { w: 6, sh: [-6, -3] }) + S('M0,-48q-18,-22 0,-48q18,26 0,48Z', '#f0a037', { w: 5, sh: [-3, 5], dark: '#e04b2f' }));
const defs = `<radialGradient id="glow"><stop offset="0" stop-color="#ffb84d" stop-opacity=".55"/><stop offset="1" stop-color="#ffb84d" stop-opacity="0"/></radialGradient><radialGradient id="vig" cx=".5" cy=".42" r=".75"><stop offset=".35" stop-color="#0c080c" stop-opacity="0"/><stop offset="1" stop-color="#0c080c" stop-opacity=".96"/></radialGradient><linearGradient id="fall" x1="0" x2="0" y1="0" y2="1"><stop offset=".3" stop-color="#0c080c" stop-opacity="0"/><stop offset=".8" stop-color="#0c080c" stop-opacity=".9"/></linearGradient>`;
const bricks = (c, r, y1 = 0, y2 = 760) => { let g = `<rect width="1920" height="1080" fill="${c}"/>`; for (let y = y1, k = 0; y < y2; y += 62, k++) for (let x = -80 * (k % 2); x < 1920; x += 160) if (r() < 0.55) g += `<rect x="${x + 5}" y="${y + 5}" width="150" height="52" rx="8" fill="${mix(c, 0.72 + r() * 0.24)}" stroke="${INK}" stroke-width="5" opacity=".8"/>`; return g; };
const SCENES = {
  bg_0: () => { const r = rng(5); let g = bricks('#4b3d38', r); for (let a = 0; a < 4; a++) { const x = 60 + a * 480; g += arch(x, 60, 360, 620, '#1d1518'); for (let j = 0; j < 4; j++) for (let i = 0; i < 4; i++) g += T('translate(0,0)', f.skull(x + 62 + i * 80, 260 + j * 106, 0.62 + r() * 0.1)); } return g + candle(480, 470, 1.5) + candle(960, 430, 1.7) + candle(1440, 470, 1.5); },
  bg_1: () => { const r = rng(9); let g = bricks('#2f4244', r); for (let a = 0; a < 5; a++) { const x = 20 + a * 384; g += arch(x, 80, 300, 640, '#16262b', L(`M${x + 150},100V700M${x + 20},330h260`, 12) + F(el(x + 150, 210, 44), '#5f9a94') + F(el(x + 150, 210, 26), '#a9d6c4')); } g += S('M-20,560q120,-30 240,0t240,0t240,0t240,0t240,0t240,0t240,0t260,0v540h-1960Z', '#235f66', { w: 12, sh: [0, 20] }); return g + candle(355, 420, 1.4) + candle(1124, 420, 1.4) + candle(1508, 420, 1.4); },
  bg_2: () => { const r = rng(13); let g = bricks('#3d2f45', r); for (let a = 0; a < 4; a++) { const x = 40 + a * 490; g += arch(x, 40, 370, 680, '#1c1322') + T(`translate(${x + 60} 210) scale(.78)`, S('M20,560V150q20,-60 140,-60q120,0 140,60v410Z', '#7d7488', { in: L('M60,300h200M60,420h200', 8, '#4c4357') }) + f.skull(160, 90, 1.2) + S('M104,34l-6,-52l32,24l30,-38l30,38l32,-24l-6,52Z', '#b98f35')); } for (const x of [445, 935, 1425]) g += S(`M${x - 38},0h76v330l-38,-40l-38,40Z`, '#7b2230', { w: 9, in: F(`M${x - 18},110h36v40h22v26h-22v60h-36v-60h-22v-26h22Z`, '#d9a93b') }); return g + candle(445, 520, 1.5) + candle(935, 520, 1.5) + candle(1425, 520, 1.5); },
};
SCENES.title = () => {
  const r = rng(3); let g = bricks('#3a2c33', r, 0, 1080);
  g += S('M560,1100V430q0,-390 400,-400q420,10 420,400v670Z', '#140d14', { w: 16, sh: [0, 0] });
  g += `<circle cx="970" cy="560" r="420" fill="url(#glow)"/>`;
  for (let i = 0; i < 5; i++) g += S(`M${430 - i * 90},${700 + i * 86}h${1080 + i * 180}v90h${-1080 - i * 180}Z`, mix('#7a6a64', 0.62 + i * 0.09), { w: 10, sh: [0, -34] });
  g += T('translate(596 70) scale(2.35)', f.PROPS.coffin());
  g += T('translate(270 400) scale(1.3)', f.crew('knight', 'orc')) + T('translate(1240 400) scale(1.3)', f.crew('ranger', 'goblin')) + T('translate(520 590) scale(1.25)', f.crew('cleric', 'dwarf')) + T('translate(960 590) scale(1.25)', f.crew('mage', 'ratfolk'));
  return g + candle(180, 560, 1.7) + candle(1740, 560, 1.7) + candle(90, 860, 2) + candle(1840, 860, 2);
};
SCENES.map = () => { const r = rng(21); let g = `<rect width="1920" height="1080" fill="#1a1217"/>` + S('M60,50q900,-40 1800,10q30,480 -6,970q-900,40 -1790,0q-30,-480 -4,-980Z', '#cbb78e', { w: 12, dark: '#8f7a55', sh: [-18, -16] }); for (let i = 0; i < 60; i++) g += F(el(90 + r() * 1740, 80 + r() * 900, 4 + r() * 30, 3 + r() * 14), `rgba(110,80,45,${0.05 + r() * 0.1})`); g += L('M150,960q60,-20 90,10M1700,130q50,30 90,0', 6, '#8f7a55'); return g; };
SCENES.defs = defs;
SCENES.over = { bg_0: '<rect width="1920" height="1080" fill="url(#vig)"/><rect width="1920" height="1080" fill="url(#fall)"/>', title: '<rect width="1920" height="1080" fill="url(#vig)"/>' };
SCENES.over.bg_1 = SCENES.over.bg_2 = SCENES.over.bg_0; SCENES.over.map = '';

// ---------------------------------------------------------------- icons: 128 x 128
const gold = '#d9a93b', red = '#a32a33', steel = '#a9abb5', wood = '#8a5a30', bo = f.bone, teal = '#5fa3a6', o = { w: 6, sh: [-7, -5] };
const s = (d, c, x) => S(d, c, Object.assign({}, o, x));
const drop = (x, y, k) => `M${x},${y - 34 * k}q${30 * k},${36 * k} 0,${56 * k}q${-30 * k},${-20 * k} 0,${-56 * k}Z`;
const link = (x, y, r) => T(`translate(${x} ${y}) rotate(${r})`, L('M-14,-9h28a9,9 0 0,1 0,18h-28a9,9 0 0,1 0,-18Z', 15) + L('M-14,-9h28a9,9 0 0,1 0,18h-28a9,9 0 0,1 0,-18Z', 7, steel));
const flame = (x, y, k = 1) => T(`translate(${x} ${y}) scale(${k})`, s('M0,0q-18,-22 0,-48q18,26 0,48Z', '#f0a037', { dark: '#e04b2f', sh: [-3, 5], w: 5 }));
const ICONS = {
  // skill marks, by what a skill mostly does
  m_blade: () => s('M96,14l14,4l-4,16l-54,54l-14,-14Z', steel) + s('M26,66l36,36l-10,8l-34,-34Z', gold) + L('M34,92l-16,18', 15) + L('M34,92l-16,18', 7, wood),
  m_shield: () => s('M20,24q44,-14 88,0q6,60 -44,88q-50,-28 -44,-88Z', red, { in: F('M56,20h16v86h-16Z', bo) }),
  m_shove: () => s('M14,46h44v-26l54,44l-54,44v-26h-44Z', gold),
  m_grit: () => s('M30,40q0,-20 18,-18q6,-12 20,-6q12,-8 20,4q16,0 14,20l-4,44q-32,22 -60,0Z', '#cf8d72', { in: L('M48,22v26M66,18v28M84,22v24M30,62q30,10 68,0', 5) }) + s('M40,86h50v24h-50Z', '#6c6f7b'),
  m_chain: () => link(36, 92, -45) + link(64, 64, -45) + link(92, 36, -45),
  m_bolt: () => s('M76,8l-50,62h30l-14,50l58,-68h-32Z', '#f1d56b'),
  m_water: () => s(drop(64, 62, 1.7), teal, { dark: '#2b6d75' }) + L('M48,74q4,16 16,20', 6, '#d9f0e4'),
  m_sin: () => f.skull(62, 70, 0.84),
  m_stone: () => s('M30,110v-60q2,-36 34,-36q34,0 34,36v60Z', '#8d8b84', { in: L('M50,48h28M64,34v34M46,84h36', 7, '#55534f') }) + L('M20,112h88', 9),
  m_heart: () => s('M64,110q-54,-36 -46,-70q10,-26 46,-6q36,-20 46,6q8,34 -46,70Z', red),
  m_stun: () => s('M64,10l12,34l36,-4l-26,26l18,32l-36,-12l-24,28l-2,-36l-34,-14l34,-14Z', gold),
  m_vigor: () => s('M30,104q-18,-44 22,-52q-6,-26 18,-42q0,24 18,36q24,22 8,54q-32,20 -66,4Z', '#f0a037', { dark: '#c9402b' }),
  // loot
  finger: () => s('M50,112V44q0,-28 16,-30q16,2 16,30v68Z', bo, { in: L('M50,60h14M50,82h14', 5) + F('M58,20h16v16h-16Z', '#cf8d72') }) + s('M42,84h48v16h-48Z', gold),
  bread: () => s('M14,84q-4,-50 50,-52q54,2 50,52q-50,18 -100,0Z', '#b9763a', { in: L('M40,42l10,22M62,38l8,24M84,42l6,20', 6, '#e8c78a') }) + F(el(44, 78, 6) + el(62, 80, 6)),
  knuckles: () => s('M14,40q50,-20 100,0v24q-50,26 -100,0Z', steel, { in: F(el(30, 50, 8) + el(53, 48, 8) + el(76, 48, 8) + el(98, 50, 8)) }) + s('M26,74q38,18 76,0l-6,24q-32,14 -64,0Z', steel),
  smallsins: () => s('M22,22h72l12,8v78h-84Z', '#5a2230', { in: F('M94,30h12v78h-12Z', bo) }) + f.skull(58, 62, 0.42) + L('M22,96h72', 5, gold),
  cockerel: () => s('M20,60q10,-20 40,-10q20,-30 36,-26l2,24q-4,56 -44,56q-34,-6 -34,-44Z', '#a5532c', { in: L('M44,66q14,16 32,2', 6) }) + s('M88,28q4,-16 16,-12l0,14Z', red) + s('M24,58q-22,-18 -12,-38q18,4 26,32Z', '#4f6146') + L('M50,102v16M66,102v16', 7, gold),
  coppercrown: () => s('M14,96l-2,-64l28,26l24,-42l24,42l28,-26l-2,64Z', '#c8703a') + F('M68,46l-14,24h12l-8,20l22,-26h-12Z', '#fff7c9'),
  manacles: () => L(el(34, 80, 20) + el(94, 80, 20), 17) + L(el(34, 80, 20) + el(94, 80, 20), 8, '#a5532c') + link(48, 46, -50) + link(80, 46, 50),
  dice: () => s('M16,54l40,-14l26,22l-6,44l-40,8l-24,-24Z', bo, { in: F(el(38, 84, 6) + el(56, 72, 6) + el(50, 54, 5)) }) + s('M72,20l34,4l8,34l-26,12l-22,-20Z', bo, { in: F(el(86, 36, 5) + el(98, 50, 5)) }),
  shovel: () => L('M100,20L58,68', 18) + L('M100,20L58,68', 9, wood) + s('M36,54l34,34l-12,20q-30,10 -44,8q-2,-18 6,-48Z', steel) + s('M88,10l28,26l-10,10l-28,-26Z', wood),
  fatpurse: () => s('M42,46q-44,34 -28,64q50,16 100,0q14,-30 -28,-64Z', '#7a5330') + s('M36,20q28,14 56,0l-8,28h-40Z', '#7a5330') + L('M38,48h52', 9, gold) + F(el(64, 82, 13), gold),
  waxboots: () => s('M36,14h42l2,54q34,6 34,34h-78Z', '#8a5a30', { in: F('M36,14h42v16h-42Z', '#e5bd59') + L('M50,46l16,4M50,60l16,4', 5) }) + s('M32,100h84v12h-84Z', '#3f2d20'),
  gloves: () => s('M34,112V70l-18,-14q0,-14 14,-10l12,8V26q10,-10 14,2q10,-14 16,0q10,-10 14,4q12,-6 12,10v32l-10,38Z', '#3b2a4c', { in: L('M56,30v24M72,30v24M86,36v20', 5) }) + s('M32,96h60v16h-60Z', gold),
  holywater: () => s('M14,34h100q-4,38 -38,42v20h-24v-20q-34,-4 -38,-42Z', '#8d8b84', { in: F('M20,40h88q-40,16 -88,0Z', teal) }) + s('M36,94h56v18h-56Z', '#8d8b84') + s(drop(106, 92, 0.6), teal),
  twicebell: () => s('M22,92q20,-10 20,-46q4,-28 22,-28q18,0 22,28q0,36 20,46Z', gold) + s(el(64, 102, 11), wood) + L('M12,40q-8,18 0,34M116,40q8,18 0,34', 6, gold),
  blackcandle: () => s('M42,116V56q22,-10 44,0v60Z', '#3a2f40', { in: L('M54,62v24M74,62v14', 6, '#66566e') }) + T('translate(64,52)', s('M0,0q-18,-22 0,-44q18,22 0,44Z', '#8f6fc0', { dark: '#4c2f74', w: 5 })),
  courtesy: () => L('M34,118L74,30', 17) + L('M34,118L74,30', 8, wood) + s('M64,12q48,-8 48,34q-2,30 -30,40q-6,-34 -34,-46Z', steel, { in: L('M106,20q8,30 -20,60', 7, red) }),
  hourglass: () => s('M28,14h72q0,36 -26,50q26,14 26,50h-72q0,-36 26,-50q-26,-14 -26,-50Z', '#bfd6d2', { in: F('M40,30h48l-24,30ZM36,110q28,-26 56,0Z', gold) }) + s('M20,8h88v14h-88ZM20,106h88v14h-88Z', wood),
  wedding: () => L(el(44, 72, 28), 18) + L(el(44, 72, 28), 9, gold) + L(el(84, 72, 28), 18) + L(el(84, 72, 28), 9, steel) + s('M44,20l12,12l-12,14l-12,-14Z', teal),
  stormcock: () => L('M64,118V50', 11) + L('M64,118V50', 4, steel) + s('M16,40q20,-6 28,8q14,8 30,-4q4,-26 22,-26l14,12l-12,6q0,34 -38,34q-34,0 -44,-30Z', gold) + F('M92,72l-14,22h10l-6,18l20,-24h-10Z', '#fff7c9') + L('M36,92h56', 7),
  halo: () => L(el(64, 56, 46, 20), 19) + `<path d="M22,48a46,20 0 1,1 20,26M60,76a46,20 0 0,0 26,-3" fill="none" stroke="${gold}" stroke-width="9"/>` + L('M26,96l8,-10M60,108v-14M98,96l-8,-10', 6, gold),
  pickledheart: () => s('M30,30h68v74q-34,18 -68,0Z', '#a9c9a0', { dark: '#5f7f5a', in: F('M66,92q-28,-18 -24,-34q8,-12 22,-2q18,-10 24,2q2,16 -22,34Z', red) }) + s('M26,16h76v18h-76Z', wood),
  ferryman: () => s(el(64, 64, 48), gold, { in: L(el(64, 64, 36), 4) }) + f.skull(62, 68, 0.52),
  moondial: () => s(el(64, 64, 50), '#39485c') + s('M74,24q-40,10 -36,46q8,32 42,30q-26,-12 -26,-38q2,-24 20,-38Z', '#efe2bd') + F(el(92, 48, 4) + el(88, 78, 5), '#efe2bd'),
  wardrum: () => s('M16,44q48,-24 96,0v50q-48,26 -96,0Z', red, { in: L('M16,50l24,46l24,-42l24,42l24,-46', 6, bo) }) + s('M16,44q48,-24 96,0q-48,26 -96,0Z', bo),
  pins: () => [[36, 24, 14], [64, 14, 0], [94, 26, -14]].map(([x, y, r]) => T(`rotate(${r} ${x} ${y})`, L(`M${x},${y}V108`, 9) + L(`M${x},${y}V108`, 3, steel) + s(el(x, y, 11), '#3a2f40'))).join(''),
  teeth: () => s('M28,34h72v70q-36,18 -72,0Z', '#bfd6d2', { dark: '#7c9a98', in: F('M40,60h16l-4,24h-8ZM62,54h16l-4,26h-8ZM78,72h16l-4,24h-8ZM50,84h16l-4,18h-8Z', '#f6ecd4') + L('M40,60h16l-4,24h-8ZM62,54h16l-4,26h-8ZM78,72h16l-4,24h-8Z', 3) }) + s('M24,18h80v18h-80Z', wood),
  // map marks
  n_fight: () => T('rotate(0)', L('M22,22L96,96M106,22L32,96', 19) + L('M22,22L96,96M106,22L32,96', 9, steel) + L('M80,106l26,-26M48,106l-26,-26', 13) + L('M80,106l26,-26M48,106l-26,-26', 5, gold)),
  n_elite: () => f.skull(62, 78, 0.8) + s('M28,38l-4,-34l22,14l18,-18l18,18l22,-14l-4,34Z', gold),
  n_vault: () => T('translate(-6,-30) scale(.44)', f.PROPS.crate()) + T('translate(0,0)', ''),
  n_event: () => s('M36,44q0,-32 30,-32q34,2 32,34q-2,18 -22,26v14h-22v-26q22,-6 20,-16q-2,-12 -14,-6q-2,2 -2,8Z', gold) + s(el(65, 106, 12), gold),
  n_camp: () => L('M20,112L104,86M24,86L108,112', 19) + L('M20,112L104,86M24,86L108,112', 9, wood) + flame(64, 92, 1.7),
  n_shop: () => T('translate(0,4)', s('M42,46q-44,34 -28,64q50,8 100,0q14,-30 -28,-64Z', '#7a5330') + s('M36,20q28,14 56,0l-8,28h-40Z', '#7a5330') + F(el(64, 82, 15), gold)),
  n_boss: () => T('translate(2,8) scale(.98)', f.skull(62, 74, 0.95) + s('M20,34l-6,-38l28,16l22,-20l22,20l28,-16l-6,38Z', red)),
};
ICONS.n_vault = () => T('translate(-8,-52) scale(.45)', f.PROPS.crate());
// ---------------------------------------------------------------- things that fly about, pointing right
const FX = {
  fx_arrow: () => L('M14,64h84', 13) + L('M14,64h84', 6, '#d8c79c') + F('M92,46l30,18l-30,18Z', INK) + F('M96,53l19,11l-19,11Z', '#c8c9cf') + s('M8,48l22,8v16l-22,8l8,-16Z', red),
  fx_hook: () => L('M10,64h70', 14) + L('M10,64h70', 7, steel) + s('M78,54h14q22,-6 18,-28q18,14 8,36q-8,16 -26,18q22,2 26,22q-26,2 -30,-26h-10Z', steel),
  fx_net: () => L('M64,10L118,64L64,118L10,64ZM37,37l54,54M91,37l-54,54M64,10v108M10,64h108', 13) + L('M64,10L118,64L64,118L10,64ZM37,37l54,54M91,37l-54,54M64,10v108M10,64h108', 6, '#d8c79c') + F(el(64, 10, 9) + el(118, 64, 9) + el(64, 118, 9) + el(10, 64, 9), '#6d6a63'),
  fx_link: () => L('M36,44h56a20,20 0 0,1 0,40h-56a20,20 0 0,1 0,-40Z', 24) + L('M36,44h56a20,20 0 0,1 0,40h-56a20,20 0 0,1 0,-40Z', 12, steel),
  fx_skull: () => s('M20,60q-20,-10 -16,-30q14,10 24,4Z', '#8f6fc0') + f.skull(68, 68, 0.9),
  fx_shard: () => s('M24,84l16,-56l44,10l22,46l-40,24Z', '#8d8b84'),
  fx_hammer: () => L('M64,60v60', 20) + L('M64,60v60', 10, wood) + s('M14,14h100v52h-100Z', gold, { in: L('M36,14v52M92,14v52', 7, '#8a5a30') }),
  fx_cloud: () => s('M20,90q-20,-26 14,-36q2,-32 36,-26q26,-8 32,20q26,8 10,42Z', '#6b7280', { sh: [-6, -10] }),
  fx_note: () => s('M46,20l52,-8v66q-4,20 -24,16q-14,-10 4,-22l10,-2v-38l-32,6v50q-4,20 -24,16q-14,-10 4,-22l10,-2Z', '#b8e0d2'),
  fx_egg: () => s('M30,70q0,-50 34,-54q34,4 34,54q-2,40 -34,42q-32,-2 -34,-42Z', '#d9cdb0', { in: F(el(54, 50, 6) + el(74, 76, 8) + el(48, 86, 5), '#7c9a4a') }),
  fx_ember: () => s('M64,112q-46,-8 -38,-50q8,-10 14,-4q-2,-32 26,-48q0,24 18,34q28,58 -20,68Z', '#f0a037', { dark: '#e04b2f', sh: [-2, 7] }),
  fx_goo: () => s(el(64, 64, 40, 36), '#7c9a4a', { in: F(el(50, 52, 8), '#d6e08a') }),
  fx_dirt: () => s('M22,88l10,-44l34,-20l36,26l6,40l-44,20Z', '#6a4a30'),
  fx_rune: () => L(el(64, 64, 56) + el(64, 64, 44) + 'M64,20L102,86H26ZM64,108L26,42H102Z', 9) + L(el(64, 64, 56) + el(64, 64, 44) + 'M64,20L102,86H26ZM64,108L26,42H102Z', 4, '#ffffff'),
};
module.exports = { FX, TILES, SCENES, ICONS };
