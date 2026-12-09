import { Diagram } from './lib.mjs';

export default function () {
  const d = new Diagram({ w: 1700, h: 760, title: 'Publication States', subtitle: 'Shebar Janala · Internal · life cycle of one candidate revision', badge: 'PROPOSED (TO-BE)', badgeColor: '#15803D' });
  d.box(60, 330, 200, 80, 'New candidate', ['Valid submission'], 'external');
  d.box(420, 320, 240, 100, 'Pending', ['Waiting for review'], 'changed');
  d.box(420, 130, 240, 80, 'Changes requested', ['An edit creates a revision'], 'new');
  d.box(420, 560, 240, 80, 'Snoozed', ['Has a review date'], 'changed');
  d.box(900, 150, 240, 80, 'Rejected', ['Reason recorded'], 'changed');
  d.box(900, 330, 240, 80, 'Published', ['Visible to citizens'], 'new');
  d.box(900, 550, 240, 80, 'Duplicate', ['Linked to a service'], 'changed');
  d.box(1380, 240, 240, 80, 'Superseded', ['A newer version is live'], 'new');
  d.box(1380, 430, 240, 80, 'Revoked', ['Hidden at once'], 'risk');
  d.edge([[260, 370], [420, 370]]);
  d.edge([[480, 320], [480, 210]], { t: 'request changes', at: [480, 265] });
  d.edge([[600, 210], [600, 320]], { t: 'new revision', at: [600, 265] });
  d.edge([[480, 420], [480, 560]], { t: 'postpone', at: [480, 490] });
  d.edge([[600, 560], [600, 420]], { t: 'reopen', at: [600, 490] });
  d.edge([[660, 370], [900, 370]], { t: 'approve exact revision', at: [807, 370] });
  d.edge([[660, 340], [720, 340], [720, 190], [900, 190]], { t: 'reject', at: [720, 260] });
  d.edge([[660, 400], [720, 400], [720, 590], [900, 590]], { t: 'link duplicate', at: [720, 490] });
  d.edge([[1140, 350], [1250, 350], [1250, 280], [1380, 280]], { t: 'newer version', at: [1310, 280] });
  d.edge([[1140, 390], [1250, 390], [1250, 470], [1380, 470]], { t: 'withdraw', at: [1310, 470] });
  d.legend(60, 710, [['changed', 'Existing state, changed'], ['new', 'New state'], ['risk', 'Withdrawn'], ['external', 'Start']]);
  return d;
}
