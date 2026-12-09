import { Diagram } from './lib.mjs';

export default function () {
  const d = new Diagram({ w: 2240, h: 1150, title: 'Diagram 1 — Existing System Architecture', subtitle: 'Shebar Janala · Internal — not for public distribution', badge: 'EXISTING (AS-IS)', badgeColor: '#2563EB' });
  d.zone(40, 110, 1840, 130, 'External clients');
  [['Flutter app', 'Android (iOS scaffold only)', 180, 'existing'], ['Citizen browser', 'Next.js website', 620, 'external'], ['Staff browser', 'Admin dashboard', 1060, 'external'], ['USSD aggregator', 'No live link identified', 1500, 'optional']]
    .forEach(([t, s, x, k]) => d.box(x, 146, 300, 76, t, [s], k));

  d.zone(40, 290, 1840, 510, 'Vercel (pdx1) · Next.js 15 modular monolith', { color: '#1D4ED8', fill: '#F5F9FF', titleX: 820 });
  d.zone(80, 325, 1760, 150, 'Entry points', { fill: '#FFFFFF' });
  d.box(180, 360, 740, 100, 'REST API  /api/v1', ['71 route files · 102 handlers · each handler does its own access checks'], 'existing', { tags: ['F-01', 'F-04', 'F-19'] });
  d.box(1060, 360, 740, 100, 'Server-rendered pages (citizen, admin, civic)', ['Middleware guards pages · 12 page files query the database directly'], 'existing', { tags: ['F-01', 'F-06'] });
  d.edge([[330, 222], [330, 325]], { t: 'REST · bearer token', at: [330, 265] });
  d.edge([[770, 222], [770, 325]], { t: 'Pages + REST · cookies', at: [770, 265] });
  d.edge([[1210, 222], [1210, 325]], { t: 'Pages + REST · same host', at: [1210, 265] });
  d.edge([[1650, 222], [1650, 325]], { t: 'REST callback · secret', at: [1650, 265] }, { dashed: true });

  d.zone(80, 525, 1760, 250, 'In-process modules (20 in total, main groups shown)', { fill: '#FFFFFF' });
  d.edge([[960, 475], [960, 525]], { t: 'in-process calls', at: [1040, 500] });
  [['Sign-in & roles', ['Phone PIN, Google, email', 'Token rotation'], ['F-05', 'F-06', 'F-24']],
    ['Catalogue & rules', ['Eligibility rule engine', 'Ranking, saved, plans'], ['F-01', 'F-02', 'F-03']],
    ['AI conversation', ['Redaction, BM25 search', 'Checks + safe templates'], ['F-08', 'F-18', 'F-20']],
    ['Discovery (scraper)', ['Fetch, extract, review', 'Optional AI draft'], ['F-09', 'F-10', 'F-26']],
    ['Admin & jobs', ['Audit hash chain', 'Jobs started by hand'], ['F-12', 'F-14', 'F-21']],
    ['Civic & voice', ['USSD, identity, places', 'Speech, issue photos'], ['F-04', 'F-07', 'F-29']],
  ].forEach(([t, s, tags], i) => d.box(100 + i * 290, 565, 270, 120, t, s, 'existing', { tags }));
  d.note(525, 745, 'Shared data access: Drizzle ORM with one database credential', { size: 14, weight: 600 });

  d.zone(1960, 290, 240, 510, 'Data');
  d.box(1985, 420, 190, 240, 'Turso / libSQL', ['One database', '50 tables', 'SQLite file for', 'development'], 'existing', { shape: 'db', tags: ['F-13', 'F-16', 'F-17'] });
  d.edge([[1880, 540], [1985, 540]]);
  d.note(1932, 505, 'libSQL', { size: 12 });
  d.note(1932, 522, 'HTTPS', { size: 12 });

  d.zone(40, 880, 1840, 170, 'External services (used when configured)', { titleX: 270 });
  d.box(100, 925, 270, 100, 'Identity', ['Firebase Authentication', 'Google sign-in keys'], 'external');
  d.box(390, 925, 560, 100, 'AI providers', ['Jev semantic model (redacted text)', 'Optional LLM: Anthropic / OpenAI / DeepSeek · embeddings'], 'external');
  d.box(970, 925, 270, 100, 'Government websites', ['1 automated: dss.gov.bd', 'Others added by hand'], 'external');
  d.box(1550, 925, 270, 100, 'Other providers', ['Speech, OpenStreetMap', 'SMS and S3 (optional)'], 'external');
  d.edge([[235, 685], [235, 925]], { t: 'HTTPS', at: [235, 840] });
  d.edge([[815, 685], [815, 925]], { t: 'HTTPS', at: [815, 840] });
  d.edge([[1055, 685], [1055, 840], [900, 840], [900, 925]], { t: 'optional draft', at: [977, 840] }, { dashed: true });
  d.edge([[1180, 685], [1180, 925]], { t: 'HTTPS, staff-triggered', at: [1180, 840] });
  d.edge([[1685, 685], [1685, 925]], { t: 'HTTPS', at: [1685, 840] });
  d.legend(60, 1095, [['existing', 'Implemented'], ['external', 'External party'], ['optional', 'Not confirmed live'], ['dashed', 'Optional path'], ['tag', 'Finding number in document 08']]);
  return d;
}
