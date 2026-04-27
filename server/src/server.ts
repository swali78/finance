import { createApp } from './app';
import { connectDb } from './config/db';
import { env } from './config/env';
import { startRecurringJob } from './services/recurring.service';

async function main() {
  await connectDb();
  const app = createApp();

  app.listen(env.PORT, () => {
    // eslint-disable-next-line no-console
    console.log(`[finflow] listening on http://localhost:${env.PORT}`);
  });

  if (env.NODE_ENV !== 'test') {
    startRecurringJob();
  }
}

main().catch((err) => {
  // eslint-disable-next-line no-console
  console.error('Failed to start:', err);
  process.exit(1);
});
