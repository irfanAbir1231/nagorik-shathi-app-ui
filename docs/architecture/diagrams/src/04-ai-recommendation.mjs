import { Diagram } from './lib.mjs';

export default function () {
  const d = new Diagram({ w: 2480, h: 1040, title: 'Diagram 4 — AI Service Recommendation Workflow', subtitle: 'Shebar Janala · Internal · AI helps understand and explain; approved rules decide', badge: 'PROPOSED (TO-BE)', badgeColor: '#15803D' });
  d.zone(40, 110, 2400, 130, 'Citizen', { color: '#64748B' });
  d.zone(40, 255, 2400, 170, 'AI Gateway · probabilistic · calls approved external AI providers over HTTPS', { color: '#7C3AED', fill: '#FAF7FF' });
  d.zone(40, 440, 2400, 370, 'Citizen runtime · deterministic control', { color: '#1D4ED8', fill: '#F5F9FF', titleX: 300 });
  d.zone(40, 830, 2400, 130, 'Data', { color: '#0F766E', fill: '#F3FBFA' });
  const W = 168, X = (c) => 70 + (c - 1) * 198, mid = (c) => X(c) + W / 2;

  d.box(X(1), 144, W, 80, 'Citizen message', ['Flutter or web'], 'external');
  d.box(X(1), 510, W, 100, '1. Protect input', ['Sign-in, limits,', 'remove identifiers'], 'existing');
  d.box(X(2), 296, W, 100, '2. Understand', ['Intent, stated facts,', 'injection flag'], 'changed');
  d.box(X(3), 510, W, 100, '3. Evidence', ['Accept, ask, or', 'leave unknown'], 'existing');
  d.box(X(4), 510, W, 100, '4. Retrieve', ['Published only:', 'keyword + vector'], 'changed');
  d.box(X(5), 505, W, 110, '5. Rule engine', ['Approved rules'], 'changed', { shape: 'hex' });
  d.box(X(6), 465, W, 56, 'May be eligible', [], 'existing', { size: 14 });
  d.box(X(6), 532, W, 56, 'Needs information', [], 'existing', { size: 14 });
  d.box(X(6), 599, W, 56, 'Appears ineligible', [], 'existing', { size: 14 });
  d.box(X(7), 505, W, 110, '6. Locked plan', ['Rank; fix verdicts,', 'reasons, sources'], 'changed');
  d.box(X(8), 296, W, 100, '7. Explain', ['Writes only from', 'the locked plan'], 'changed');
  d.box(X(9), 296, W, 100, '8. Verify', ['Model returns', 'typed findings'], 'changed');
  d.box(X(10), 505, W, 110, '9. Matches plan?', ['Amounts, names,', 'verdicts'], 'existing', { shape: 'hex', size: 14 });
  d.box(X(10), 690, W, 84, 'Safe template', ['From the same plan'], 'existing');
  d.box(X(11), 505, W, 110, '10. Published?', ['Recheck every', 'service'], 'new', { shape: 'hex', size: 14 });
  d.box(X(11), 690, W, 84, 'Rebuild answer', ['Drop withdrawn'], 'new');
  d.box(X(12), 139, W, 90, '11. Answer', ['Reasons, sources;', 'office decides'], 'changed');
  d.box(X(4), 862, 366, 80, 'Published services, rules, index', ['Read-only'], 'new', { shape: 'db', size: 15 });
  d.box(X(7), 862, W, 80, 'Decision record', ['Protected'], 'changed', { shape: 'db', size: 14 });

  d.edge([[mid(1), 224], [mid(1), 510]], { t: 'HTTPS', at: [mid(1), 465] });
  d.edge([[mid(1) + 50, 510], [mid(1) + 50, 346], [X(2), 346]], { t: 'redacted', at: [mid(1) + 50, 430] });
  d.edge([[X(2) + W, 346], [mid(3), 346], [mid(3), 510]], { t: 'typed facts', at: [mid(3), 430] });
  d.edge([[X(3) + W, 560], [X(4), 560]]);
  d.edge([[X(4) + W, 560], [X(5), 560]]);
  d.edge([[mid(4), 862], [mid(4), 610]], { t: 'search', at: [mid(4), 775] });
  d.edge([[mid(5), 862], [mid(5), 615]], { t: 'rules', at: [mid(5), 775] });

  // rule engine fans out to three result groups, then merges
  const a = X(6) - 15, b = X(6) + W + 15;
  d.edge([[X(5) + W, 560], [X(6), 560]]);
  d.edge([[a, 560], [a, 493], [X(6), 493]]);
  d.edge([[a, 560], [a, 627], [X(6), 627]]);
  d.edge([[X(6) + W, 560], [X(7), 560]]);
  d.edge([[X(6) + W, 493], [b, 493], [b, 560]], null, { head: false });
  d.edge([[X(6) + W, 627], [b, 627], [b, 560]], null, { head: false });

  d.edge([[mid(7), 505], [mid(7), 346], [X(8), 346]], { t: 'locked plan', at: [mid(7), 430] });
  d.edge([[X(8) + W, 346], [X(9), 346]]);
  d.edge([[X(9) + W, 346], [mid(10), 346], [mid(10), 505]], { t: 'draft + findings', at: [mid(10), 430] });
  d.edge([[X(10) + W, 560], [X(11), 560]], { t: 'yes', at: [X(10) + W + 15, 540] });
  d.edge([[mid(10), 615], [mid(10), 690]], { t: 'no', at: [mid(10), 652] });
  d.edge([[X(10) + W, 715], [X(10) + W + 15, 715], [X(10) + W + 15, 590], [X(11) + 9, 590]]);
  d.edge([[mid(11), 615], [mid(11), 690]], { t: 'no', at: [mid(11), 652] });
  d.edge([[X(11) + W, 560], [mid(12), 560], [mid(12), 229]], { t: 'yes', at: [mid(12), 430] });
  d.edge([[X(11) + W, 732], [mid(12), 732], [mid(12), 560]], null, { head: false });
  d.edge([[mid(7) + 40, 615], [mid(7) + 40, 745], [X(10), 745]], { t: 'injection flag or AI timeout', at: [mid(8) + 100, 745] }, { dashed: true });
  d.edge([[mid(7) - 40, 615], [mid(7) - 40, 862]], { t: 'audit', at: [mid(7) - 40, 800] }, { dashed: true });
  d.legend(60, 993, [['existing', 'Existing logic, kept'], ['changed', 'Existing logic, changed'], ['new', 'New recommendation'], ['external', 'Citizen input'], ['solid', 'Request / step'], ['dashed', 'Fallback / asynchronous']]);
  return d;
}
