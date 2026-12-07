const { test } = require('node:test');
const assert = require('node:assert/strict');
const { evidenceKey } = require('../src/evidenceKey');

const uid = '3f2b1c9e-7a4d-4e6b-9c1d-0a1b2c3d4e5f';

test('own folder, matching extension is accepted', () => {
  assert.equal(evidenceKey(uid, `${uid}/1765100000000000.png`, 'PNG'), `${uid}/1765100000000000.png`);
  assert.equal(evidenceKey(uid, `${uid}/1765100000000000.jpeg`, 'JPG'), `${uid}/1765100000000000.jpeg`);
  assert.equal(evidenceKey(uid, `${uid}/1765100000000000.pdf`, 'pdf'), `${uid}/1765100000000000.pdf`);
});
test('another user\'s folder, a missing key or a nested path is refused', () => {
  assert.equal(evidenceKey(uid, '11111111-1111-1111-1111-111111111111/1.png', 'PNG'), null);
  assert.equal(evidenceKey(uid, undefined, 'PNG'), null);
  assert.equal(evidenceKey(uid, `${uid}/sub/1.png`, 'PNG'), null);
  assert.equal(evidenceKey(uid, `pending-upload/r/1-a.png`, 'PNG'), null);
});
test('extension must match the file type and be PNG, JPG or PDF', () => {
  assert.equal(evidenceKey(uid, `${uid}/1.png`, 'PDF'), null);
  assert.equal(evidenceKey(uid, `${uid}/1.exe`, 'PNG'), null);
});
