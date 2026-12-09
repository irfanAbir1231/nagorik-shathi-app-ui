import { Diagram } from './lib.mjs';

export default function () {
  const d = new Diagram({ w: 2260, h: 1080, title: 'Diagram 5 — Government Data Scraping & Approval Workflow', subtitle: 'Shebar Janala · Internal · only an administrator approval moves data into the published stage', badge: 'PROPOSED (TO-BE)', badgeColor: '#15803D' });
  [[40, 300, 'Sources & schedule', '#64748B', '#F8FAFC'], [390, 300, 'Scraper · Z4', '#7C3AED', '#FAF7FF'], [740, 300, 'Ingestion worker · Z2', '#B45309', '#FFFCF5'], [1090, 360, 'Stage 2 · Pending review', '#D97706', '#FFF9EB'], [1500, 360, 'Stage 3 · Published', '#15803D', '#F5FDF7'], [1910, 310, 'Citizen-facing use', '#1D4ED8', '#F5F9FF']]
    .forEach(([x, w, t, color, fill]) => d.zone(x, 110, w, 890, t, { color, fill }));

  d.box(70, 180, 240, 80, 'Scheduler', ['Per source'], 'new');
  d.box(70, 340, 240, 80, 'Crawl task queue', ['In PostgreSQL'], 'new');
  d.box(70, 520, 240, 90, 'Government websites', ['Approved sources'], 'external');
  d.box(420, 340, 240, 80, 'Lease task', ['Via ingestion API'], 'new');
  d.box(420, 520, 240, 90, 'Fetch page', ['Allow-list, robots.txt,', 'size and pace limits'], 'changed');
  d.box(420, 700, 240, 90, 'Extract', ['Fields + source', 'evidence'], 'changed');
  d.box(770, 160, 240, 120, 'Stage 1 · Raw copies', ['Immutable, restricted', 'URL, time, hash'], 'new', { shape: 'db', size: 15 });
  d.box(770, 335, 240, 90, 'Dead-letter queue', ['Alert, inspect, replay'], 'new');
  d.box(770, 520, 240, 90, 'Validate', ['Normalise, de-duplicate,', 'detect changes'], 'changed');
  d.box(770, 700, 240, 90, 'Submission queue', ['Retries with back-off'], 'new');
  d.edge([[190, 260], [190, 340]], null, { dashed: true });
  d.edge([[310, 380], [420, 380]], { t: 'task', at: [365, 360] }, { dashed: true });
  d.edge([[540, 420], [540, 520]]);
  d.edge([[420, 565], [310, 565]], { t: 'HTTPS', at: [365, 545] });
  d.edge([[540, 610], [540, 700]]);
  d.edge([[660, 745], [770, 745]], { t: 'REST/mTLS', at: [715, 725] });
  d.edge([[890, 700], [890, 610]], { t: 'async job', at: [890, 655] }, { dashed: true });
  d.edge([[890, 520], [890, 425]], { t: 'retries used up', at: [890, 472] }, { dashed: true });
  d.edge([[660, 545], [715, 545], [715, 220], [770, 220]], { t: 'upload', at: [715, 295] });

  d.box(1130, 320, 280, 120, 'Candidate revision', ['Service, rules,', 'documents, evidence'], 'changed', { shape: 'db' });
  d.box(1130, 515, 280, 100, 'Administrator review', ['Compare with source'], 'changed', { shape: 'hex', size: 15 });
  d.box(1130, 720, 130, 90, 'Request', ['changes'], 'new');
  d.box(1280, 720, 130, 90, 'Rejected', ['with reason'], 'changed');
  d.edge([[1010, 220], [1270, 220], [1270, 320]], { t: 'evidence link', at: [1150, 220] });
  d.edge([[1010, 565], [1065, 565], [1065, 365], [1130, 365]], { t: 'candidate', at: [1065, 475] });
  d.edge([[1270, 440], [1270, 515]]);
  d.edge([[1200, 615], [1200, 720]], { t: 'modify', at: [1200, 665] });
  d.edge([[1340, 615], [1340, 720]], { t: 'reject', at: [1340, 665] });
  d.edge([[1130, 765], [1108, 765], [1108, 405], [1130, 405]]);
  d.note(1195, 840, 'New revision, reviewed again', { size: 12.5 });

  d.box(1550, 515, 260, 100, 'Publish transaction', ['Version, pointer,', 'audit, outbox'], 'new');
  d.box(1550, 340, 260, 80, 'Outbox', ['Publish / update / revoke'], 'new');
  d.box(1550, 170, 260, 100, 'AI knowledge index', ['Rebuildable copy'], 'changed', { shape: 'db' });
  d.box(1550, 720, 260, 110, 'Current published', ['One version per service'], 'new', { shape: 'db' });
  d.edge([[1410, 565], [1550, 565]], { t: 'approve', at: [1475, 545] });
  d.edge([[1680, 515], [1680, 420]]);
  d.edge([[1680, 340], [1680, 270]], { t: 'async', at: [1680, 305] }, { dashed: true });
  d.edge([[1680, 615], [1680, 720]]);

  d.box(1945, 340, 240, 100, 'AI retrieval', ['Rechecks current', 'version'], 'changed');
  d.box(1945, 725, 240, 100, 'Flutter & citizen web', ['Same published API'], 'changed');
  d.edge([[1810, 220], [2065, 220], [2065, 340]], { t: 'search results', at: [1940, 220] });
  d.edge([[1810, 795], [1945, 795]], { t: 'read only', at: [1877, 815] });
  d.edge([[1810, 750], [1880, 750], [1880, 390], [1945, 390]], { t: 'version check', at: [1880, 560] });
  d.note(1680, 880, 'Withdrawal removes the pointer:', { size: 12.5 });
  d.note(1680, 899, 'the service is hidden at once', { size: 12.5 });
  d.legend(60, 1035, [['changed', 'Existing code, changed'], ['new', 'New recommendation'], ['external', 'External'], ['solid', 'Synchronous / data access'], ['dashed', 'Asynchronous']]);
  return d;
}
