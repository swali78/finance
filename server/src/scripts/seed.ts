import { connectDb, disconnectDb } from '../config/db';
import { User } from '../models/User';
import { Category, SYSTEM_CATEGORIES } from '../models/Category';
import { Transaction } from '../models/Transaction';
import { Budget } from '../models/Budget';
import { Goal } from '../models/Goal';
import { hashPassword } from '../utils/password';

async function run() {
  await connectDb();
  const email = 'demo@finflow.app';
  await User.deleteOne({ email });
  const passwordHash = await hashPassword('demo1234');
  const user = await User.create({ email, passwordHash, name: 'Demo Analyst' });

  await Category.deleteMany({ userId: user._id });
  const cats = await Category.insertMany(
    SYSTEM_CATEGORIES.map((c) => ({ ...c, userId: user._id, isSystem: true })),
  );
  const catByName = new Map(cats.map((c) => [c.name, c]));

  const now = new Date();
  const txs: Array<Record<string, unknown>> = [];
  for (let i = 0; i < 60; i++) {
    const d = new Date(now);
    d.setUTCDate(d.getUTCDate() - i);
    if (i % 7 === 0) {
      txs.push({
        userId: user._id,
        type: 'income',
        amount: 2400,
        categoryId: catByName.get('Salary')!._id,
        date: d,
        note: 'Weekly draw',
      });
    }
    const rotations = ['Dining', 'Food', 'Tech', 'Travel', 'Entertainment', 'Bills', 'Housing'];
    const name = rotations[i % rotations.length];
    txs.push({
      userId: user._id,
      type: 'expense',
      amount: Number((40 + Math.random() * 260).toFixed(2)),
      categoryId: catByName.get(name)!._id,
      date: d,
      note: `${name} purchase`,
    });
  }
  await Transaction.insertMany(txs);

  await Budget.deleteMany({ userId: user._id });
  await Budget.insertMany([
    { userId: user._id, categoryId: catByName.get('Dining')!._id, monthlyLimit: 500 },
    { userId: user._id, categoryId: catByName.get('Travel')!._id, monthlyLimit: 1200 },
    { userId: user._id, categoryId: catByName.get('Tech')!._id, monthlyLimit: 800 },
  ]);

  await Goal.deleteMany({ userId: user._id });
  await Goal.insertMany([
    {
      userId: user._id,
      name: 'Capital Reserve',
      targetAmount: 50000,
      currentAmount: 37500,
      targetDate: new Date(now.getUTCFullYear(), 11, 31),
    },
    {
      userId: user._id,
      name: 'Sabbatical Fund',
      targetAmount: 12000,
      currentAmount: 4200,
    },
  ]);

  // eslint-disable-next-line no-console
  console.log('Seeded demo account: demo@finflow.app / demo1234');
  await disconnectDb();
}

run().catch(async (err) => {
  // eslint-disable-next-line no-console
  console.error(err);
  await disconnectDb();
  process.exit(1);
});
