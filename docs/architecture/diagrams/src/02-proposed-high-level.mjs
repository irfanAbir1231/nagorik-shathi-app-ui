import { Diagram } from './lib.mjs';

export default function () {
  const d = new Diagram({ w: 2000, h: 1290, title: 'Diagram 2 — Proposed High-Level Architecture', subtitle: 'Shebar Janala · Internal — not for public distribution', badge: 'PROPOSED (TO-BE)', badgeColor: '#15803D' });
  d.zone(20, 478, 1570, 612, 'MZ — management zone / internal', { color: '#1E3A8A', fill: '#EEF2FF', strong: true, titleX: 1010, titleY: 1072 });
  d.zone(480, 110, 1080, 120, 'External clients');
  d.box(650, 142, 220, 70, 'Flutter app', ['Citizen mobile'], 'existing');
  d.box(920, 142, 220, 70, 'Citizen browser', ['Citizen website'], 'external');
  d.box(1260, 142, 240, 70, 'Staff browser', ['Admin dashboard'], 'external');
  d.zone(480, 290, 1080, 140, 'DMZ — public ingress', { color: '#DC2626', fill: '#FFF8F8' });
  d.box(640, 326, 520, 84, 'WAF · CDN · API gateway / reverse proxy', ['TLS, routing, size and rate limits'], 'new');
  d.box(1240, 326, 280, 84, 'Admin access proxy', ['Staff identity, MFA, device check'], 'new');
  d.edge([[760, 212], [760, 326]], { t: 'HTTPS/REST', at: [760, 260] });
  d.edge([[1030, 212], [1030, 326]], { t: 'HTTPS', at: [1030, 260] });
  d.edge([[1380, 212], [1380, 326]], { t: 'HTTPS', at: [1380, 260] });

  d.zone(480, 490, 1080, 210, 'Core modular monolith — one codebase, three isolated runtimes', { color: '#B45309', fill: '#FFFCF5' });
  d.box(510, 534, 320, 136, 'Worker runtime', ['Ingestion API, schedules,', 'indexing, notifications', 'Uses: database, files, AI'], 'changed');
  d.box(860, 534, 320, 136, 'Citizen runtime', ['Web pages and API, rules,', 'search, AI orchestration', 'Uses: database, AI'], 'changed');
  d.box(1220, 534, 320, 136, 'Admin runtime', ['Review, approve, publish,', 'withdraw', 'Uses: database, files'], 'changed');
  d.edge([[1020, 410], [1020, 534]], { t: 'HTTPS', at: [1020, 460] });
  d.edge([[1380, 410], [1380, 534]], { t: 'HTTPS', at: [1380, 460] });

  d.zone(40, 490, 340, 210, 'Scraper subsystem', { color: '#7C3AED', fill: '#FAF7FF' });
  d.box(70, 534, 280, 136, 'Scraper workers', ['Site connectors', 'Fetch and extract', 'No database access'], 'changed');
  d.edge([[350, 600], [510, 600]], { t: ['REST/mTLS', 'lease, submit'], at: [430, 565] });

  for (const x of [670, 1020, 1380]) d.edge([[x, 670], [x, 760]], null, { head: false });
  d.edge([[670, 760], [1760, 760]], null, { head: false });
  [670, 960, 1020, 1300, 1380].forEach((x) => d.dot(x, 760));
  d.note(1478, 788, 'Each runtime reaches', { size: 13, weight: 600 });
  d.note(1478, 806, 'only its listed targets', { size: 13, weight: 600 });

  d.zone(480, 830, 680, 220, 'Private data services', { color: '#0F766E', fill: '#F3FBFA' });
  d.box(520, 880, 300, 140, 'PostgreSQL', ['Separate schemas and roles', 'Job queue, outbox, audit', 'Text search + pgvector'], 'new', { shape: 'db' });
  d.box(870, 880, 260, 140, 'Object storage', ['Raw evidence', 'Reviewed files', 'Locked audit copies'], 'new', { shape: 'db' });
  d.edge([[670, 760], [670, 880]], { t: 'SQL/TLS', at: [670, 800] });
  d.edge([[960, 760], [960, 880]], { t: 'HTTPS', at: [960, 800] });
  d.zone(1220, 830, 340, 220, 'AI subsystem', { color: '#15803D', fill: '#F5FDF7', titleX: 1360 });
  d.box(1250, 880, 280, 140, 'AI Gateway', ['Provider keys, model policy,', 'redaction check, quotas', 'No database access'], 'new');
  d.edge([[1300, 760], [1300, 880]], { t: 'REST/mTLS', at: [1300, 800] });
  d.zone(1620, 490, 340, 200, 'External services');
  d.box(1650, 540, 280, 110, 'Sign-in, SMS, maps', ['Approved providers only'], 'external');
  d.edge([[1760, 760], [1760, 650]], { t: 'HTTPS allow-list', at: [1760, 720] });

  d.zone(40, 1100, 1920, 120, 'External — outbound targets', { titleX: 380 });
  d.box(70, 1132, 280, 70, 'Government websites', ['Approved sources only'], 'external');
  d.box(1250, 1132, 280, 70, 'AI providers', ['Semantic, LLM, embeddings, speech'], 'external');
  d.edge([[140, 670], [140, 1132]], { t: 'HTTPS allow-list', at: [140, 900] });
  d.edge([[280, 670], [280, 1075], [1000, 1075], [1000, 1020]], { t: 'one-time evidence upload (HTTPS)', at: [560, 1075] });
  d.edge([[1390, 1020], [1390, 1132]], { t: 'HTTPS allow-list', at: [1390, 1075] });
  d.legend(60, 1250, [['existing', 'Existing, kept'], ['changed', 'Existing code, changed'], ['new', 'New recommendation'], ['external', 'External'], ['solid', 'Synchronous / data access']]);
  return d;
}
