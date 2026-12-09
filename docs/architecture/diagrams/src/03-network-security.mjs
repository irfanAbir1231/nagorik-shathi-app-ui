import { Diagram } from './lib.mjs';

export default function () {
  const d = new Diagram({ w: 2300, h: 1400, title: 'Diagram 3 — Proposed Network & Security Architecture', subtitle: 'Shebar Janala · Internal — not for public distribution · all unlisted traffic is denied', badge: 'PROPOSED (TO-BE)', badgeColor: '#15803D' });
  d.zone(40, 484, 2220, 696, 'MZ — management zone / internal network (Z2 to Z5)', { color: '#1E3A8A', fill: '#EEF2FF', strong: true, titleX: 1450, titleY: 1148 });
  d.zone(560, 110, 1080, 120, 'Z0 · External environment — users (untrusted)', { color: '#64748B' });
  d.box(660, 142, 260, 72, 'Citizen devices', ['Flutter app and browsers'], 'external');
  d.box(1250, 142, 260, 72, 'Staff devices', ['Managed, MFA enrolled'], 'external');
  d.zone(560, 290, 1080, 150, 'DMZ (Z1) · public ingress — no application code, no data', { color: '#DC2626', fill: '#FFF6F6', titleX: 830, strong: true });
  d.box(660, 326, 260, 92, 'DDoS · CDN · WAF', ['Edge rate limits'], 'new');
  d.box(1010, 326, 200, 92, 'API gateway', ['TLS, routing, limits'], 'new');
  d.box(1260, 326, 240, 92, 'Admin access proxy', ['Identity, MFA, device'], 'new');
  d.edge([[790, 214], [790, 326]], { t: 'HTTPS 443', at: [790, 262] });
  d.edge([[1380, 214], [1380, 326]], { t: 'HTTPS 443', at: [1380, 262] });
  d.edge([[920, 372], [1010, 372]], { t: 'F1', at: [965, 372] });

  d.zone(560, 500, 1080, 350, 'Z2 · Internal application network', { color: '#1D4ED8', fill: '#F5F9FF' });
  d.box(600, 548, 260, 90, 'Worker runtime', ['+ internal ingestion API'], 'changed');
  d.box(980, 548, 240, 90, 'Citizen runtime', ['Citizen pages and API'], 'changed');
  d.box(1260, 548, 240, 90, 'Admin runtime', ['Private admin pages'], 'changed');
  d.edge([[1110, 418], [1110, 548]], { t: 'F2 · HTTPS 8443', at: [1110, 462] });
  d.edge([[1380, 418], [1380, 548]], { t: 'F3 · HTTPS 8443', at: [1380, 462] });
  for (const x of [730, 1110, 1380]) d.edge([[x, 638], [x, 690]], null, { head: false });
  d.edge([[730, 690], [1850, 690]], { t: 'F4 / F5 · mTLS 8443', at: [1700, 690] });
  [730, 1010, 1110, 1380, 1410].forEach((x) => d.dot(x, 690));
  d.box(1280, 740, 260, 84, 'Core egress proxy', ['Provider allow-list'], 'new');
  d.edge([[1410, 690], [1410, 740]], { t: 'F12a', at: [1455, 715] });

  d.zone(560, 920, 680, 200, 'Z5 · Database / data network — no public route', { color: '#0F766E', fill: '#F3FBFA', titleY: 1108 });
  d.box(620, 960, 240, 120, 'PostgreSQL', ['One role per runtime', 'Private endpoint'], 'new', { shape: 'db' });
  d.box(890, 960, 240, 120, 'Object storage', ['Private endpoint', 'Per-bucket permissions'], 'new', { shape: 'db' });
  d.edge([[740, 690], [740, 960]], { t: 'F7 · TLS 5432', at: [740, 880] });
  d.edge([[1010, 690], [1010, 960]], { t: 'F8 · HTTPS 443', at: [1010, 880] });

  d.zone(60, 500, 420, 450, 'Z4 · Scraper / ingestion network', { color: '#7C3AED', fill: '#FAF7FF' });
  d.box(120, 548, 300, 130, 'Scraper workers', ['No inbound route', 'No database access'], 'changed');
  d.box(120, 800, 300, 110, 'Scraper egress proxy', ['Source allow-list,', 'blocks private addresses'], 'new');
  d.edge([[420, 580], [600, 580]], { t: 'F6 · mTLS 8443', at: [515, 555] });
  d.edge([[270, 678], [270, 800]], { t: 'F11a', at: [270, 738] });
  d.edge([[420, 650], [520, 650], [520, 1160], [1060, 1160], [1060, 1080]], { t: 'F9 · HTTPS 443 · write-only upload', at: [770, 1160] });

  d.zone(1760, 500, 480, 450, 'Z3 · AI processing network', { color: '#15803D', fill: '#F5FDF7' });
  d.box(1850, 645, 300, 90, 'AI Gateway', ['No database route'], 'new');
  d.box(1850, 820, 300, 90, 'AI egress proxy', ['Provider allow-list'], 'new');
  d.edge([[2000, 735], [2000, 820]], { t: 'F10a', at: [2000, 778] });

  d.zone(60, 1200, 2180, 125, 'Z0 · External environment — outbound services (untrusted)', { color: '#64748B', titleX: 450 });
  d.box(120, 1232, 300, 74, 'Government websites', ['Approved sources'], 'external');
  d.box(1260, 1232, 300, 74, 'Sign-in, SMS, maps', ['Approved providers'], 'external');
  d.box(1850, 1232, 300, 74, 'AI providers', ['Approved providers'], 'external');
  d.edge([[270, 910], [270, 1232]], { t: 'F11 · HTTPS 443', at: [270, 1060] });
  d.edge([[1410, 824], [1410, 1232]], { t: 'F12 · HTTPS 443', at: [1410, 1060] });
  d.edge([[2000, 910], [2000, 1232]], { t: 'F10 · HTTPS 443', at: [2000, 1060] });

  const panel = (x, y, w, title, rows, color) => {
    d.zone(x, y, w, 330, title, { color, fill: '#FFFFFF' });
    rows.forEach((r, i) => d.note(x + 18, y + 56 + i * 25, r, { size: 13.5, anchor: 'start' }));
  };
  panel(60, 110, 450, 'Blocked and tested', ['✕  Internet, AI Gateway or scraper → PostgreSQL', '✕  DMZ → data network', '✕  Citizen runtime → raw evidence or drafts', '✕  Internet → admin or worker runtime', '✕  Scraper → AI Gateway', '✕  Scraper → any other internal service', '', 'Management plane (not drawn): CI/CD, secrets,', 'monitoring and emergency access, all with MFA'], '#DC2626');
  panel(1760, 110, 480, 'Who may use each flow', ['F1   Edge protection → API gateway', 'F2, F3   Gateway → citizen; proxy → admin', 'F4, F5   Citizen and worker → AI Gateway', 'F6   Scraper → ingestion API (scraper starts it)', 'F7   All three runtimes → database', 'F8   Admin and worker → object storage', 'F9   Scraper → raw-evidence bucket only', 'F10, F11   AI and scraper egress', 'F12   Citizen and worker → approved services'], '#475569');
  d.legend(60, 1360, [['changed', 'Existing code, changed'], ['new', 'New recommendation'], ['external', 'External, untrusted'], ['solid', 'Permitted connection']]);
  return d;
}
