import { Diagram } from './lib.mjs';

export default function () {
  const d = new Diagram({ w: 2200, h: 1130, title: 'Diagram 6 — Database & Data Flow Architecture', subtitle: 'Shebar Janala · Internal · access matrix: which process may reach which data', badge: 'PROPOSED (TO-BE)', badgeColor: '#15803D' });
  const x0 = 320, cw = 228, y0 = 310, rh = 82;
  const cx = (i) => x0 + i * cw + (i >= 5 ? 24 : 0);
  d.zone(30, 110, 270, 920, 'Process · database role');
  d.zone(x0 - 10, 110, cw * 5 + 10, 920, 'One managed PostgreSQL service — separate schemas · SQL over TLS', { color: '#0F766E', fill: '#F3FBFA' });
  d.zone(cx(5) - 10, 110, cw * 3 + 10, 920, 'Private object storage — HTTPS', { color: '#7C3AED', fill: '#FAF7FF' });

  [['identity + citizen', 'Accounts, chats, plans', 'Auth and citizen'], ['published + knowledge', 'Versions, rules, vectors', 'Publication'], ['catalogue + ingest', 'Drafts and candidates', 'Catalogue, discovery'], ['jobs + outbox', 'Queue and events', 'Platform'], ['audit', 'Staff actions', 'Audit'], ['Raw evidence', 'Fetched pages', 'Discovery'], ['Reviewed files', 'Approved documents', 'Catalogue'], ['Audit copies', 'Locked exports', 'Audit']]
    .forEach(([t, s, owner], i) => d.box(cx(i), 150, cw - 10, 135, t, [s, `Owner: ${owner}`], 'new', { shape: 'db', size: 15 }));

  // w = can change data, r = read only
  const w = (...t) => ['changed', t], r = (...t) => ['existing', t];
  [['Citizen runtime', 'citizen_app', 'changed', [w('Own records', 'read and write'), r('Read current', 'versions only'), null, w('Add jobs through', 'functions'), w('Add events'), null, null, null]],
    ['Admin runtime', 'admin_app', 'changed', [w('Limited account', 'administration'), w('Publish, withdraw', 'by function only'), w('Draft and review'), w('Add events'), w('Add events,', 'limited read'), r('Short-lived', 'read links'), w('Add files'), null]],
    ['Indexing worker', 'index_worker', 'changed', [null, w('Read published,', 'rebuild index'), null, w('Read events,', 'update own'), null, null, null, null]],
    ['Ingestion worker', 'ingest_worker', 'changed', [null, r('Limited read for', 'duplicate checks'), w('ingest schema:', 'read and write'), w('Own jobs'), null, w('Records and', 'upload links'), null, null]],
    ['Operations worker', 'ops_worker', 'changed', [w('Retention', 'functions only'), null, null, w('Maintenance'), r('Read for export'), null, null, w('Write copies')]],
    ['Scraper', 'no database role', 'changed', [null, null, null, null, null, w('One-time', 'write only'), null, null]],
    ['AI Gateway', 'no database role', 'new', Array(8).fill(null)],
    ['Flutter and browsers', 'API only', 'external', Array(8).fill(null)],
  ].forEach(([name, role, kind, cells], row) => {
    const y = y0 + row * rh;
    d.box(45, y, 240, rh - 12, name, [role], kind, { size: 15 });
    cells.forEach((c, i) => {
      if (!c) d.box(cx(i), y, cw - 10, rh - 12, '—', [], 'optional');
      else d.box(cx(i), y, cw - 10, rh - 12, c[1][0], c[1].slice(1), c[0], { size: 13.5 });
    });
  });
  d.note(x0 + 5, 988, 'migration_owner changes the database structure only during an approved release. The civic schema stays switched off until separately approved.', { size: 14, anchor: 'start' });
  d.note(x0 + 5, 1013, 'Citizen records also use row-level security. The citizen runtime can never read drafts, pending candidates, rejected items or raw pages.', { size: 14, anchor: 'start' });
  d.legend(40, 1080, [['changed', 'May change data (limited as stated)'], ['existing', 'Read only'], ['optional', 'No access'], ['new', 'Data store (recommended)']]);
  return d;
}
