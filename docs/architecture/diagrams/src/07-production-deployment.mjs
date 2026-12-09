import { Diagram } from './lib.mjs';

export default function () {
  const d = new Diagram({ w: 2260, h: 1370, title: 'Diagram 7 — Production Deployment Architecture', subtitle: 'Shebar Janala · Internal · cloud provider not yet chosen', badge: 'PROPOSED (TO-BE)', badgeColor: '#15803D' });
  d.zone(40, 110, 300, 800, 'Build & release');
  [['Git repositories', 'Protected branches', 'existing'], ['CI pipeline', 'Tests, scans, signing', 'changed'], ['Image registry', 'Signed digests', 'new'], ['Staging', 'Fake data, restore tests', 'new'], ['Approved release', 'Short-lived credentials', 'new']]
    .forEach(([t, s, k], i) => { d.box(70, 150 + i * 150, 240, 84, t, [s], k); if (i) d.edge([[190, 84 + i * 150], [190, 150 + i * 150]]); });

  d.box(430, 150, 230, 84, 'App stores', ['Play; App Store later'], 'changed');
  d.edge([[310, 342], [385, 342], [385, 192], [430, 192]], { t: 'app release', at: [385, 265] });
  d.zone(720, 110, 900, 140, 'External users');
  d.box(750, 150, 200, 76, 'Citizen phones', ['Flutter app'], 'external');
  d.box(980, 150, 200, 76, 'Citizen browsers', ['Website'], 'external');
  d.box(1370, 150, 220, 76, 'Staff devices', ['Admin dashboard'], 'external');
  d.edge([[660, 192], [750, 192]], { t: 'install', at: [700, 170] }, { dashed: true });

  d.zone(400, 290, 1820, 800, 'Production account / project', { color: '#0F2A43', fill: '#FBFDFF' });
  d.zone(415, 508, 1790, 574, 'MZ — management zone / internal network', { color: '#1E3A8A', fill: '#EEF2FF', strong: true, titleX: 1640, titleY: 1066 });
  d.zone(720, 330, 900, 150, 'DMZ — managed public ingress', { color: '#DC2626', fill: '#FFF6F6', titleX: 1060, strong: true });
  d.box(800, 368, 220, 88, 'DDoS · CDN · WAF', ['Caches static files'], 'new');
  d.box(1070, 368, 220, 88, 'API gateway', ['Reverse proxy'], 'new');
  d.box(1370, 368, 220, 88, 'Admin access proxy', ['Identity + MFA'], 'new');
  d.edge([[850, 226], [850, 368]], { t: 'HTTPS/REST', at: [850, 270] });
  d.edge([[990, 226], [990, 368]], { t: 'HTTPS', at: [990, 270] });
  d.edge([[1480, 226], [1480, 368]], { t: 'HTTPS + MFA', at: [1480, 270] });
  d.edge([[1020, 412], [1070, 412]]);

  d.zone(720, 540, 900, 160, 'Private application containers (Z2)', { color: '#1D4ED8', fill: '#F5F9FF' });
  d.box(750, 578, 230, 100, 'Worker', ['1 or more instances'], 'changed');
  d.box(1070, 578, 260, 100, 'Citizen web + API', ['2+ replicas across zones'], 'changed');
  d.box(1370, 578, 220, 100, 'Admin dashboard', ['1 to 2 instances'], 'changed');
  d.edge([[1180, 456], [1180, 578]], { t: 'HTTPS', at: [1180, 494] });
  d.edge([[1480, 456], [1480, 578]], { t: 'HTTPS', at: [1480, 494] });
  d.zone(430, 540, 240, 160, 'Scraper jobs (Z4)', { color: '#7C3AED', fill: '#FAF7FF' });
  d.box(450, 578, 190, 100, 'Scraper', ['Runs on demand'], 'changed');
  d.edge([[640, 628], [750, 628]], { t: ['REST', 'mTLS'], at: [696, 628] });

  for (const x of [865, 1200, 1480]) d.edge([[x, 678], [x, 760]], null, { head: false });
  d.edge([[865, 760], [1795, 760]], null, { head: false });
  [865, 940, 1200, 1290, 1480].forEach((x) => d.dot(x, 760));
  d.note(1385, 785, 'Access rules per runtime', { size: 13, weight: 600 });

  d.zone(720, 820, 900, 230, 'Private managed data (Z5)', { color: '#0F766E', fill: '#F3FBFA' });
  d.box(770, 875, 340, 140, 'PostgreSQL + pgvector', ['Primary and standby', 'in separate zones', 'Connection pool, job queue'], 'new', { shape: 'db' });
  d.box(1160, 875, 340, 140, 'Object storage', ['Versioned and private', 'Raw, files, audit copies'], 'new', { shape: 'db' });
  d.edge([[940, 760], [940, 875]], { t: 'SQL/TLS', at: [940, 798] });
  d.edge([[1290, 760], [1290, 875]], { t: 'HTTPS', at: [1290, 810] });

  d.zone(1680, 540, 230, 160, 'AI network (Z3)', { color: '#15803D', fill: '#F5FDF7' });
  d.box(1700, 578, 190, 100, 'AI Gateway', ['No database access'], 'new');
  d.edge([[1795, 760], [1795, 678]], { t: 'REST/mTLS', at: [1795, 730] });

  d.zone(1950, 540, 240, 510, 'Platform services');
  [['Secrets and keys', ['Identity per', 'runtime']], ['Monitoring', ['Logs, metrics,', 'traces']], ['Alerting', ['Owners and', 'runbooks']], ['Infrastructure', ['Defined as code,', 'reviewed']]]
    .forEach(([t, s], i) => d.box(1970, 578 + i * 117, 200, 100, t, s, 'new'));

  d.edge([[545, 678], [545, 1068], [1380, 1068], [1380, 1015]], { t: 'write-only evidence upload (HTTPS)', at: [800, 1068] });
  d.edge([[310, 792], [400, 792]]);
  d.note(190, 950, 'The approved release deploys', { size: 13, weight: 600 });
  d.note(190, 969, 'signed images to every runtime', { size: 13, weight: 600 });

  d.zone(720, 1140, 900, 150, 'Separate backup account · approved location', { color: '#9333EA', fill: '#FCF8FF' });
  d.box(920, 1178, 500, 90, 'Encrypted backups', ['Point-in-time recovery, locked copies, tested restores'], 'new', { shape: 'db' });
  d.edge([[1500, 1050], [1500, 1110], [1170, 1110], [1170, 1178]], { t: 'encrypted copies', at: [1340, 1110] }, { dashed: true });
  d.note(1660, 1200, 'All runtimes use secrets (HTTPS) and send telemetry (OpenTelemetry/TLS).', { size: 13, anchor: 'start' });
  d.note(1660, 1224, 'Egress proxies and external providers are shown in Diagram 3.', { size: 13, anchor: 'start' });
  d.legend(60, 1330, [['existing', 'Existing'], ['changed', 'Existing, changed'], ['new', 'New recommendation'], ['external', 'External'], ['solid', 'Synchronous / deployment'], ['dashed', 'Asynchronous']]);
  return d;
}
