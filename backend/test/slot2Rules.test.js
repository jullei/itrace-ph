const { test } = require('node:test');
const assert = require('node:assert/strict');
const r = require('../src/slot2Rules');

const cats = [{ category_id: 1, requires_specification: false }, { category_id: 11, requires_specification: true }];
const ok = { categoryId: 1, incidentAt: '2026-11-21T08:15:00+08:00', description: 'Paid 4800 via e-wallet for a camera, seller blocked me.', cityId: 3, platform: 'Facebook Marketplace' };

test('valid form passes', () => assert.deepEqual(r.validateSubmit(r.clean(ok), cats), {}));
test('missing fields are reported', () => {
  const e = r.validateSubmit(r.clean({}), cats);
  assert.ok(e.categoryId && e.incidentAt && e.description && e.cityId);
});
test('description needs 20 characters', () => assert.ok(r.validateSubmit(r.clean({ ...ok, description: 'too short' }), cats).description));
test('Other category needs text', () => assert.ok(r.validateSubmit(r.clean({ ...ok, categoryId: 11 }), cats).categoryOther));
test('Other platform needs text; text dropped for other platforms', () => {
  assert.ok(r.validateSubmit(r.clean({ ...ok, platform: 'Other' }), cats).platformOther);
  assert.equal(r.clean({ ...ok, platformOther: 'x' }).platformOther, null);
});
test('future date refused', () => assert.ok(r.validateSubmit(r.clean({ ...ok, incidentAt: '2999-01-01T00:00:00Z' }), cats).incidentAt));
test('contact keeps digits only', () => assert.equal(r.clean({ suspectContact: '0917 000 0000' }).suspectContact, '09170000000'));
test('file types come from the bytes', () => {
  assert.equal(r.sniffType(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0])).type, 'PNG');
  assert.equal(r.sniffType(Buffer.from([0xff, 0xd8, 0xff, 0xe0])).type, 'JPG');
  assert.equal(r.sniffType(Buffer.from('%PDF-1.7')).type, 'PDF');
  assert.equal(r.sniffType(Buffer.from('MZ....mp4')), null);
});
test('file name loses folders', () => assert.equal(r.safeName('../../etc/a.png'), 'a.png'));
