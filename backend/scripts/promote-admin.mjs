import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

try {
  const email = process.argv[2]?.trim().toLowerCase();

  if (!email || !email.includes('@')) {
    console.error('Usage: node --env-file=.env scripts/promote-admin.mjs user@example.com');
    process.exitCode = 1;
  } else {
    const user = await prisma.user.findUnique({
      where: { email },
      select: { id: true, platformRole: true },
    });

    if (!user) {
      console.error('No account found for that email.');
      process.exitCode = 1;
    } else if (user.platformRole === 'SUPER_ADMIN') {
      console.log('This account is already a platform administrator.');
    } else {
      const result = await prisma.user.updateMany({
        where: {
          id: user.id,
          email,
          platformRole: 'USER',
        },
        data: { platformRole: 'SUPER_ADMIN' },
      });

      if (result.count !== 1) {
        console.error('Account role was not changed. Please retry.');
        process.exitCode = 1;
      } else {
        console.log('Platform administrator role granted successfully.');
      }
    }
  }
} catch {
  console.error('Promotion failed. Check the database connection and try again.');
  process.exitCode = 1;
} finally {
  await prisma.$disconnect();
}
