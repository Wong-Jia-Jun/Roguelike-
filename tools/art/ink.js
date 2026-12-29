// Ink helpers: every form gets a heavy uneven outline, a hatched black-side shadow and a lit side.
const INK = '#120d12';
let n = 0;
const hex = (c) => [1, 3, 5].map((i) => parseInt(c.slice(i, i + 2), 16));
const mix = (c, k, to = [18, 13, 22]) => '#' + hex(c).map((v, i) => Math.round(v * k + to[i] * (1 - k)).toString(16).padStart(2, '0')).join('');
const el = (x, y, rx, ry = rx) => `M${x - rx},${y}a${rx},${ry} 0 1,0 ${rx * 2},0a${rx},${ry} 0 1,0 ${-rx * 2},0Z`;
// solid form
function S(d, fill, o = {}) {
  const i = ++n, [sx, sy] = o.sh || [-13, -9], w = o.w || 8;
  return `<clipPath id="c${i}"><path d="${d}"/></clipPath><path d="${d}" fill="${INK}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" transform="translate(2.5,3)"/>
<g clip-path="url(#c${i})"><path d="${d}" fill="${o.dark || mix(fill, 0.5)}"/><path d="${d}" fill="url(#hatch)"/><path d="${d}" fill="${fill}" transform="translate(${sx},${sy})"/>${o.in || ''}</g>
<path d="${d}" fill="none" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/>`;
}
const L = (d, w = 5, c = INK) => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const F = (d, c = INK) => `<path d="${d}" fill="${c}"/>`;
// limb
const M = (d, c, w = 18) => L(d, w + 11) + L(d, w, mix(c, 0.55)) + `<g transform="translate(-2.5,-2)">${L(d, w * 0.62, c)}</g>`;
// bulging mismatched eyes
const look = { lid: null }; // set to a colour to draw every eye shut
const eye = (x, y, r, px = 0.3, py = 0.1, o = {}) => look.lid ? `<path d="${el(x, y, r)}" fill="${look.lid}" stroke="${INK}" stroke-width="6"/>` + L(`M${x - r * 0.9},${y + r * 0.2}q${r * 0.9},${r * 0.7} ${r * 1.8},0`, 6) : `<path d="${el(x, y, r)}" fill="${o.c || '#f3ead2'}" stroke="${INK}" stroke-width="6"/><path d="${el(x + r * px, y + r * py, r * (o.p || 0.3))}" fill="${o.pc || INK}"/>` + (o.lid ? `<clipPath id="e${++n}"><path d="${el(x, y, r)}"/></clipPath><g clip-path="url(#e${n})"><rect x="${x - r}" y="${y - r}" width="${2 * r}" height="${r * o.lid}" fill="${o.lc}"/></g>${L(`M${x - r},${y - r + r * o.lid}h${2 * r}`, 5)}` : '');
const T = (t, g) => `<g transform="${t}">${g}</g>`;
const svg = (w, h, body, o = {}) => `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="${o.vb || `0 0 ${w} ${h}`}"><defs>
<pattern id="hatch" width="9" height="9" patternUnits="userSpaceOnUse" patternTransform="rotate(38)"><rect width="4" height="9" fill="${INK}" opacity=".62"/></pattern>
<filter id="rough" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".03" numOctaves="2" seed="${o.seed || 3}" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="${o.rough ?? 8}" xChannelSelector="R" yChannelSelector="G" result="d"/>
<feTurbulence type="fractalNoise" baseFrequency=".35" numOctaves="2" seed="8" result="g"/><feColorMatrix in="g" type="matrix" values="0 0 0 0 .07  0 0 0 0 .05  0 0 0 0 .07  0 0 0 -1.6 1.02" result="gg"/><feComposite in="gg" in2="d" operator="in" result="gr"/><feMerge><feMergeNode in="d"/><feMergeNode in="gr"/></feMerge></filter></defs>
<g filter="url(#rough)">${body}</g></svg>`;
module.exports = { look, INK, S, L, F, M, T, el, eye, mix, svg };
