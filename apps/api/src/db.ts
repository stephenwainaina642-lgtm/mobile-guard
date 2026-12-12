import { Prisma, PrismaClient } from '@prisma/client';

export const prisma = new PrismaClient();

/** All tenant data access goes through here. orgId must come from a verified session. */
export function withOrg<T>(orgId: string, work: (tx: Prisma.TransactionClient) => Promise<T>) {
  return prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.org_id', ${orgId}, true)`;
    return work(tx);
  });
}
