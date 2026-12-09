// Tiny fixed-layout diagram kit: every box and connector is placed by hand.
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const FONT = "'Segoe UI', Arial, sans-serif";
export const KIND = {
  existing: { fill: '#EFF6FF', stroke: '#2563EB' },
  changed: { fill: '#FFF7E0', stroke: '#D97706' },
  new: { fill: '#ECFDF3', stroke: '#16A34A' },
  external: { fill: '#F1F5F9', stroke: '#64748B' },
  optional: { fill: '#FFFFFF', stroke: '#94A3B8', dash: '6 5' },
  risk: { fill: '#FEF2F2', stroke: '#DC2626' },
};
const LINE = '#475569';

export class Diagram {
  constructor({ w, h, title, subtitle, badge, badgeColor = '#16A34A' }) {
    Object.assign(this, { w, h, title, subtitle, badge, badgeColor });
    this.zones = []; this.lines = []; this.boxes = []; this.labels = []; this.extra = [];
    this.rects = []; this.segs = []; this.pills = []; this.warn = [];
  }

  text(x, y, s, { size = 14, weight = 400, fill = '#334155', anchor = 'middle', spacing = 0 } = {}) {
    return `<text x="${x}" y="${y}" font-size="${size}" font-weight="${weight}" fill="${fill}" text-anchor="${anchor}" letter-spacing="${spacing}">${esc(s)}</text>`;
  }

  note(x, y, s, o) { this.extra.push(this.text(x, y, s, o)); }

  zone(x, y, w, h, title, { color = '#475569', fill = '#F8FAFC', titleX = x + 16, titleY = y + 23, strong = false } = {}) {
    this.zones.push(`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="12" fill="${fill}" stroke="${color}" stroke-opacity="${strong ? 1 : 0.55}" stroke-width="${strong ? 3 : 1.5}" ${strong ? 'stroke-dasharray="12 6"' : ''}/>`
      + this.text(titleX, titleY, title.toUpperCase(), { size: strong ? 15 : 12.5, weight: 700, fill: color, anchor: 'start', spacing: 0.5 }));
  }

  box(x, y, w, h, title, sub = [], kind = 'new', { tags = [], shape = 'rect', size = 16 } = {}) {
    const k = KIND[kind];
    const attr = `fill="${k.fill}" stroke="${k.stroke}" stroke-width="1.8" ${k.dash ? `stroke-dasharray="${k.dash}"` : ''}`;
    let s;
    if (shape === 'db') {
      s = `<path d="M${x},${y + 12} C${x},${y - 4} ${x + w},${y - 4} ${x + w},${y + 12} V${y + h - 12} C${x + w},${y + h + 4} ${x},${y + h + 4} ${x},${y + h - 12} Z" ${attr}/>`
        + `<path d="M${x},${y + 12} C${x},${y + 28} ${x + w},${y + 28} ${x + w},${y + 12}" fill="none" stroke="${k.stroke}" stroke-width="1.4"/>`;
    } else if (shape === 'hex') {
      s = `<path d="M${x + 18},${y} H${x + w - 18} L${x + w},${y + h / 2} L${x + w - 18},${y + h} H${x + 18} L${x},${y + h / 2} Z" ${attr}/>`;
    } else {
      s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="8" ${attr}/>`;
    }
    const lh = 18;
    const block = size + 4 + sub.length * lh + (tags.length ? 26 : 0);
    let ty = y + (h - block) / 2 + size - 1 + (shape === 'db' ? 8 : 0);
    s += this.text(x + w / 2, ty, title, { size, weight: 600, fill: '#0F172A' });
    for (const line of sub) { ty += lh; s += this.text(x + w / 2, ty, line, { size: 13 }); }
    if (tags.length) {
      let tx = x + (w - (tags.length * 50 - 6)) / 2; ty += 10;
      for (const t of tags) {
        s += `<rect x="${tx}" y="${ty}" width="44" height="18" rx="9" fill="#DC2626"/>` + this.text(tx + 22, ty + 13, t, { size: 11, weight: 700, fill: '#FFFFFF' });
        tx += 50;
      }
    }
    for (const [line, fs] of [[title, size], ...sub.map((l) => [l, 13])]) if (line.length * fs * 0.5 > w - 8) this.warn.push(`text may overflow: ${line}`);
    if (block > h - 2) this.warn.push(`too tall: ${title}`);
    this.boxes.push(s);
    this.rects.push({ x, y, w, h, title });
  }

  // pts: orthogonal list of [x, y]. label: { t: string | string[], at: [x, y] }
  edge(pts, label, { dashed = false, head = true } = {}) {
    let d = `M${pts[0]}`;
    for (let i = 1; i < pts.length; i++) {
      const [px, py] = pts[i - 1], [x, y] = pts[i], n = pts[i + 1];
      if (px !== x && py !== y) this.warn.push(`diagonal segment ${pts[i - 1]} -> ${pts[i]}`);
      this.segs.push([px, py, x, y]);
      if (!n) { d += ` L${x},${y}`; continue; }
      const a = Math.min(8, Math.hypot(x - px, y - py) / 2), b = Math.min(8, Math.hypot(n[0] - x, n[1] - y) / 2);
      d += ` L${x - Math.sign(x - px) * a},${y - Math.sign(y - py) * a} Q${x},${y} ${x + Math.sign(n[0] - x) * b},${y + Math.sign(n[1] - y) * b}`;
    }
    this.lines.push(`<path d="${d}" fill="none" stroke="${LINE}" stroke-width="1.8" ${dashed ? 'stroke-dasharray="7 5"' : ''} ${head ? 'marker-end="url(#a)"' : ''}/>`);
    if (label) this.label(label.at[0], label.at[1], label.t);
  }

  dot(x, y) { this.lines.push(`<circle cx="${x}" cy="${y}" r="4.5" fill="${LINE}"/>`); }

  label(x, y, t) {
    const rows = Array.isArray(t) ? t : [t];
    const w = Math.max(...rows.map((r) => r.length)) * 6.2 + 12, h = rows.length * 16 + 6;
    let s = `<rect x="${x - w / 2}" y="${y - h / 2}" width="${w}" height="${h}" rx="5" fill="#FFFFFF" stroke="#CBD5E1"/>`;
    rows.forEach((r, i) => { s += this.text(x, y - h / 2 + 15 + i * 16, r, { size: 12, fill: '#1E293B' }); });
    this.labels.push(s);
    this.pills.push({ x: x - w / 2, y: y - h / 2, w, h, t: rows.join(' ') });
  }

  legend(x, y, items) {
    let cx = x;
    for (const [kind, name] of items) {
      if (kind === 'solid' || kind === 'dashed') {
        this.extra.push(`<path d="M${cx},${y + 9} h34" stroke="${LINE}" stroke-width="2" ${kind === 'dashed' ? 'stroke-dasharray="7 5"' : ''} marker-end="url(#a)"/>`); cx += 44;
      } else if (kind === 'tag') {
        this.extra.push(`<rect x="${cx}" y="${y}" width="40" height="18" rx="9" fill="#DC2626"/>` + this.text(cx + 20, y + 13, 'F-00', { size: 11, weight: 700, fill: '#FFFFFF' })); cx += 48;
      } else {
        const k = KIND[kind];
        this.extra.push(`<rect x="${cx}" y="${y}" width="26" height="18" rx="4" fill="${k.fill}" stroke="${k.stroke}" stroke-width="1.8" ${k.dash ? `stroke-dasharray="${k.dash}"` : ''}/>`); cx += 34;
      }
      this.extra.push(this.text(cx, y + 14, name, { size: 13, anchor: 'start' }));
      cx += name.length * 6.6 + 34;
    }
  }

  // Layout lint: lines through boxes, labels over boxes, line crossings.
  check() {
    const hit = ([a, b, c, d], r) => Math.max(a, c) > r.x + 3 && Math.min(a, c) < r.x + r.w - 3 && Math.max(b, d) > r.y + 3 && Math.min(b, d) < r.y + r.h - 3;
    for (const s of this.segs) for (const r of this.rects) if (hit(s, r)) this.warn.push(`line ${s} crosses box "${r.title}"`);
    for (const p of this.pills) for (const r of this.rects) if (p.x < r.x + r.w - 2 && p.x + p.w > r.x + 2 && p.y < r.y + r.h - 2 && p.y + p.h > r.y + 2) this.warn.push(`label "${p.t}" overlaps "${r.title}"`);
    for (let i = 0; i < this.pills.length; i++) for (let j = i + 1; j < this.pills.length; j++) {
      const a = this.pills[i], b = this.pills[j];
      if (a.x < b.x + b.w && a.x + a.w > b.x && a.y < b.y + b.h && a.y + a.h > b.y) this.warn.push(`labels overlap: "${a.t}" / "${b.t}"`);
    }
    const H = this.segs.filter((s) => s[1] === s[3]), V = this.segs.filter((s) => s[0] === s[2]);
    for (const h of H) for (const v of V) if (v[0] > Math.min(h[0], h[2]) + 2 && v[0] < Math.max(h[0], h[2]) - 2 && h[1] > Math.min(v[1], v[3]) + 2 && h[1] < Math.max(v[1], v[3]) - 2) this.warn.push(`crossing at ${v[0]},${h[1]}`);
    return this.warn;
  }

  svg() {
    const bw = this.badge.length * 8.6 + 30;
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${this.w}" height="${this.h}" viewBox="0 0 ${this.w} ${this.h}" font-family="${FONT}">
<defs><marker id="a" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="${LINE}"/></marker></defs>
<rect width="100%" height="100%" fill="#FFFFFF"/>
<rect width="${this.w}" height="84" fill="#0F2A43"/>
${this.text(40, 40, this.title, { size: 26, weight: 700, fill: '#FFFFFF', anchor: 'start' })}
${this.text(40, 66, this.subtitle, { size: 14, fill: '#BFD3E6', anchor: 'start' })}
<rect x="${this.w - bw - 40}" y="26" width="${bw}" height="32" rx="16" fill="${this.badgeColor}"/>
${this.text(this.w - 40 - bw / 2, 47, this.badge, { size: 13, weight: 700, fill: '#FFFFFF' })}
${[...this.zones, ...this.lines, ...this.boxes, ...this.labels, ...this.extra].join('\n')}
</svg>`;
  }
}
