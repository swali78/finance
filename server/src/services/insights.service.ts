import { Types } from 'mongoose';
import { Transaction } from '../models/Transaction';
import { Category } from '../models/Category';

function startOfUTC(d: Date): Date {
  return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()));
}
function addDays(d: Date, days: number): Date {
  const x = new Date(d);
  x.setUTCDate(x.getUTCDate() + days);
  return x;
}
function monthStart(year: number, month: number): Date {
  return new Date(Date.UTC(year, month, 1));
}

interface Totals { income: number; expense: number }

async function totalsInRange(userId: Types.ObjectId, from: Date, to: Date): Promise<Totals> {
  const rows = await Transaction.aggregate<{ _id: 'income' | 'expense'; total: number }>([
    { $match: { userId, date: { $gte: from, $lt: to } } },
    { $group: { _id: '$type', total: { $sum: '$amount' } } },
  ]);
  const totals: Totals = { income: 0, expense: 0 };
  for (const r of rows) totals[r._id] = r.total;
  return totals;
}

export async function dashboardSnapshot(userIdStr: string) {
  const userId = new Types.ObjectId(userIdStr);
  const now = new Date();
  const today = startOfUTC(now);

  const thisMonthStart = monthStart(now.getUTCFullYear(), now.getUTCMonth());
  const nextMonthStart = monthStart(now.getUTCFullYear(), now.getUTCMonth() + 1);

  const last30From = addDays(today, -29);
  const prev30From = addDays(today, -59);

  const allTimeRows = await Transaction.aggregate<{ _id: 'income' | 'expense'; total: number }>([
    { $match: { userId } },
    { $group: { _id: '$type', total: { $sum: '$amount' } } },
  ]);
  const allTime: Totals = { income: 0, expense: 0 };
  for (const r of allTimeRows) allTime[r._id] = r.total;

  const thisMonth = await totalsInRange(userId, thisMonthStart, nextMonthStart);

  const thisWeekStart = addDays(today, -6);
  const lastWeekStart = addDays(today, -13);
  const thisWeek = await totalsInRange(userId, thisWeekStart, addDays(today, 1));
  const lastWeek = await totalsInRange(userId, lastWeekStart, thisWeekStart);

  const sparkAgg = await Transaction.aggregate<{ _id: string; total: number }>([
    { $match: { userId, type: 'expense', date: { $gte: last30From, $lt: addDays(today, 1) } } },
    {
      $group: {
        _id: {
          $dateToString: { date: '$date', format: '%Y-%m-%d', timezone: 'UTC' },
        },
        total: { $sum: '$amount' },
      },
    },
  ]);
  const sparkMap = new Map(sparkAgg.map((r) => [r._id, r.total]));
  const spark: Array<{ date: string; total: number }> = [];
  for (let i = 0; i < 30; i++) {
    const d = addDays(last30From, i);
    const key = d.toISOString().slice(0, 10);
    spark.push({ date: key, total: sparkMap.get(key) ?? 0 });
  }

  const balance = allTime.income - allTime.expense;
  const savingsRate =
    thisMonth.income === 0 ? 0 : Math.max(0, (thisMonth.income - thisMonth.expense) / thisMonth.income);

  const weekDeltaPct =
    lastWeek.expense === 0 ? null : (thisWeek.expense - lastWeek.expense) / lastWeek.expense;

  const recent = await Transaction.find({ userId }).sort({ date: -1 }).limit(5).lean();

  return {
    balance,
    monthlyIncome: thisMonth.income,
    monthlyExpense: thisMonth.expense,
    monthlySavings: thisMonth.income - thisMonth.expense,
    savingsRate,
    weekDeltaPct,
    spark,
    recent: recent.map((t) => ({
      id: String(t._id),
      type: t.type,
      amount: t.amount,
      categoryId: String(t.categoryId),
      date: t.date.toISOString(),
      note: t.note ?? '',
      account: t.account ?? 'Main Ledger',
      recurringRuleId: t.recurringRuleId ? String(t.recurringRuleId) : null,
      goalId: t.goalId ? String(t.goalId) : null,
    })),
  };
}

export async function monthly(userIdStr: string, isoMonth: string) {
  const userId = new Types.ObjectId(userIdStr);
  const [y, m] = isoMonth.split('-').map(Number);
  const start = monthStart(y, m - 1);
  const end = monthStart(y, m);

  const totals = await totalsInRange(userId, start, end);

  const categoryAgg = await Transaction.aggregate<{
    _id: Types.ObjectId;
    total: number;
    count: number;
  }>([
    { $match: { userId, type: 'expense', date: { $gte: start, $lt: end } } },
    { $group: { _id: '$categoryId', total: { $sum: '$amount' }, count: { $sum: 1 } } },
    { $sort: { total: -1 } },
  ]);

  const catIds = categoryAgg.map((c) => c._id);
  const cats = await Category.find({ _id: { $in: catIds } }).lean();
  const catMap = new Map(cats.map((c) => [String(c._id), c]));

  const expenseTotal = totals.expense;
  const allocation = categoryAgg.map((c) => ({
    categoryId: String(c._id),
    categoryName: catMap.get(String(c._id))?.name ?? 'Unknown',
    amount: c.total,
    count: c.count,
    share: expenseTotal === 0 ? 0 : c.total / expenseTotal,
  }));

  // 6-month cash flow series, ending with the requested month.
  const series: Array<{ month: string; income: number; expense: number }> = [];
  for (let i = 5; i >= 0; i--) {
    const s = monthStart(y, m - 1 - i);
    const e = monthStart(y, m - i);
    const t = await totalsInRange(userId, s, e);
    series.push({
      month: `${s.getUTCFullYear()}-${String(s.getUTCMonth() + 1).padStart(2, '0')}`,
      income: t.income,
      expense: t.expense,
    });
  }

  // Anomaly detection: per category, compare this month's spend to 6-month avg of previous months.
  const anomalies: Array<{
    categoryId: string;
    categoryName: string;
    amount: number;
    average: number;
    deltaPct: number;
  }> = [];
  const historyStart = monthStart(y, m - 7);
  const historyEnd = start;
  const history = await Transaction.aggregate<{
    _id: { categoryId: Types.ObjectId; month: string };
    total: number;
  }>([
    { $match: { userId, type: 'expense', date: { $gte: historyStart, $lt: historyEnd } } },
    {
      $group: {
        _id: {
          categoryId: '$categoryId',
          month: { $dateToString: { date: '$date', format: '%Y-%m', timezone: 'UTC' } },
        },
        total: { $sum: '$amount' },
      },
    },
  ]);
  const histByCat = new Map<string, number[]>();
  for (const h of history) {
    const key = String(h._id.categoryId);
    const arr = histByCat.get(key) ?? [];
    arr.push(h.total);
    histByCat.set(key, arr);
  }
  for (const c of categoryAgg) {
    const arr = histByCat.get(String(c._id)) ?? [];
    if (arr.length < 3) continue;
    const avg = arr.reduce((a, b) => a + b, 0) / arr.length;
    if (avg === 0) continue;
    const deltaPct = (c.total - avg) / avg;
    if (deltaPct >= 0.25) {
      anomalies.push({
        categoryId: String(c._id),
        categoryName: catMap.get(String(c._id))?.name ?? 'Unknown',
        amount: c.total,
        average: avg,
        deltaPct,
      });
    }
  }

  // Delta vs previous month
  const prev = await totalsInRange(userId, monthStart(y, m - 2), monthStart(y, m - 1));
  const deltaPct =
    prev.expense === 0 ? null : (totals.expense - prev.expense) / prev.expense;

  return {
    month: isoMonth,
    totals,
    deltaPct,
    cashFlow: series,
    allocation,
    anomalies,
  };
}
