import { test, after } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { prisma, withOrg } from '../src/db.ts';

after(() => prisma.$disconnect());

test('one organisation cannot read another organisation’s devices', async () => {
  const [a, b] = [randomUUID(), randomUUID()];
  for (const id of [a, b]) {
    await withOrg(id, (tx) => tx.organisation.create({ data: { id, name: 'Test' } }));
  }
  const device = await withOrg(a, (tx) =>
    tx.device.create({ data: { organisationId: a, assetTag: 'MG-1', platform: 'ANDROID' } }));

  assert.ok(await withOrg(a, (tx) => tx.device.findUnique({ where: { id: device.id } })));
  assert.equal(await withOrg(b, (tx) => tx.device.findUnique({ where: { id: device.id } })), null);
  assert.equal((await prisma.device.findMany()).length, 0);
  await assert.rejects(withOrg(b, (tx) =>
    tx.device.create({ data: { organisationId: a, assetTag: 'MG-2', platform: 'IOS' } })));
});
