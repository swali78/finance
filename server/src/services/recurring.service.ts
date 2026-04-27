import cron from 'node-cron';
import { RecurringRule, RecurringRuleDoc } from '../models/RecurringRule';
import { Transaction } from '../models/Transaction';

export function computeNextRun(cadence: RecurringRuleDoc['cadence'], from: Date): Date {
  const next = new Date(from);
  switch (cadence) {
    case 'daily':
      next.setUTCDate(next.getUTCDate() + 1);
      break;
    case 'weekly':
      next.setUTCDate(next.getUTCDate() + 7);
      break;
    case 'monthly':
      next.setUTCMonth(next.getUTCMonth() + 1);
      break;
    case 'yearly':
      next.setUTCFullYear(next.getUTCFullYear() + 1);
      break;
  }
  return next;
}

export async function materializeDueRules(now: Date = new Date()): Promise<number> {
  const due = await RecurringRule.find({ active: true, nextRunAt: { $lte: now } });
  let created = 0;

  for (const rule of due) {
    // Catch up any missed runs (e.g. server was down for a day).
    let nextRunAt = rule.nextRunAt;
    const runs: Date[] = [];
    while (nextRunAt <= now) {
      runs.push(new Date(nextRunAt));
      nextRunAt = computeNextRun(rule.cadence, nextRunAt);
    }

    if (runs.length > 0) {
      await Transaction.insertMany(
        runs.map((date) => ({
          userId: rule.userId,
          type: rule.type,
          amount: rule.amount,
          categoryId: rule.categoryId,
          date,
          note: rule.note,
          account: rule.account,
          recurringRuleId: rule._id,
        })),
      );
      created += runs.length;
      rule.lastRunAt = runs[runs.length - 1];
      rule.nextRunAt = nextRunAt;
      await rule.save();
    }
  }

  return created;
}

let task: cron.ScheduledTask | null = null;

export function startRecurringJob(): void {
  if (task) return;
  // Every hour, on the hour.
  task = cron.schedule('0 * * * *', () => {
    materializeDueRules().catch((err) => {
      // eslint-disable-next-line no-console
      console.error('[recurring] materialize failed:', err);
    });
  });
}

export function stopRecurringJob(): void {
  task?.stop();
  task = null;
}
