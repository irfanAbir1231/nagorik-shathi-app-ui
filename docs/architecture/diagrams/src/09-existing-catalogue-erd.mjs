import { Diagram } from './lib.mjs';

export default function () {
  const d = new Diagram({ w: 1900, h: 1040, title: 'Existing Catalogue, Discovery & Recommendation Tables', subtitle: 'Shebar Janala · Internal · main relationships only · 1 = one, N = many', badge: 'EXISTING (AS-IS)', badgeColor: '#2563EB' });
  const t = (x, y, n, s) => d.box(x, y, 260, 74, n, [s], 'existing', { size: 15 });
  d.zone(40, 110, 500, 870, 'Discovery', { color: '#7C3AED', fill: '#FAF7FF' });
  d.zone(580, 110, 720, 870, 'Catalogue', { color: '#1D4ED8', fill: '#F5F9FF' });
  d.zone(1340, 110, 520, 870, 'Citizen & recommendation', { color: '#0F766E', fill: '#F3FBFA' });
  t(810, 160, 'organizations', 'Who runs a service');
  t(810, 380, 'opportunities', 'Public service record');
  t(610, 600, 'eligibility_rules', 'Versioned rules');
  t(1010, 600, 'required_documents', 'What to bring');
  t(810, 730, 'documents', 'Search source text');
  t(810, 870, 'document_chunks', 'Keywords and vectors');
  t(170, 160, 'service_sources', 'Watched sites');
  t(170, 380, 'service_candidates', 'Review queue');
  t(170, 600, 'source_snapshots', 'Latest page copy');
  t(1380, 160, 'users', 'Accounts');
  t(1570, 320, 'user_profiles', 'Citizen facts');
  t(1380, 500, 'eligibility_evaluations', 'Stored results');
  t(1570, 680, 'conversations', 'Chat threads');
  t(1570, 860, 'messages', 'Chat messages');

  const rel = (pts, one, many, end = 'N') => { d.edge(pts, null, { head: false }); d.label(...one, '1'); d.label(...many, end); };
  rel([[940, 234], [940, 380]], [940, 256], [940, 358]);
  rel([[810, 197], [430, 197]], [786, 197], [454, 197]);
  rel([[170, 197], [110, 197], [110, 637], [170, 637]], [145, 197], [145, 637]);
  rel([[300, 234], [300, 380]], [300, 256], [300, 358]);
  rel([[810, 417], [430, 417]], [786, 417], [454, 417]);
  rel([[850, 454], [850, 530], [740, 530], [740, 600]], [850, 480], [740, 575]);
  rel([[1030, 454], [1030, 530], [1140, 530], [1140, 600]], [1030, 480], [1140, 575]);
  rel([[940, 454], [940, 730]], [940, 480], [940, 705]);
  rel([[940, 804], [940, 870]], [915, 820], [915, 852]);
  rel([[1070, 417], [1200, 417], [1200, 537], [1380, 537]], [1096, 417], [1354, 537]);
  rel([[1480, 234], [1480, 500]], [1480, 258], [1480, 476]);
  rel([[1640, 215], [1700, 215], [1700, 320]], [1664, 215], [1700, 297], '1');
  rel([[1640, 180], [1848, 180], [1848, 717], [1830, 717]], [1664, 180], [1848, 640]);
  rel([[1700, 754], [1700, 860]], [1700, 778], [1700, 837]);
  d.legend(60, 1005, [['existing', 'Existing table']]);
  return d;
}
