import { Request, Response } from 'express';
import { Types } from 'mongoose';
import { Budget } from '../../models/Budget';
import { Transaction } from '../../models/Transaction';
import { Category } from '../../models/Category';
import { AppError } from '../../utils/AppError';

function serialize(b: {
  _id: unknown;
  categoryId: unknown;
  monthlyLimit: number;
  rollover: boolean;
}) {
  return {
    id: String(b._id),
    categoryId: String(b.categoryId),
    monthlyLimit: b.monthlyLimit,
    rollover: b.rollover,
  };
}

function startOfMonth(d = new Date()): Date {
  return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), 1));
}
function startOfNextMonth(d = new Date()): Date {
  return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + 1, 1));
}

export async function list(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const docs = await Budget.find({ userId }).lean();
  res.json({ items: docs.map(serialize) });
}

export async function create(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const cat = await Category.findOne({ _id: req.body.categoryId, userId });
  if (!cat) throw AppError.badRequest('Category not found');
  if (cat.kind !== 'expense') throw AppError.badRequest('Budgets apply only to expense categories');

  try {
    const doc = await Budget.create({ ...req.body, userId });
    res.status(201).json(serialize(doc.toObject()));
  } catch (err) {
    if ((err as { code?: number }).code === 11000) {
      throw AppError.conflict('Budget for this category already exists');
    }
    throw err;
  }
}

export async function update(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const doc = await Budget.findOneAndUpdate(
    { _id: req.params.id, userId },
    { $set: req.body },
    { new: true, runValidators: true },
  );
  if (!doc) throw AppError.notFound('Budget not found');
  res.json(serialize(doc.toObject()));
}

export async function remove(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const r = await Budget.deleteOne({ _id: req.params.id, userId });
  if (r.deletedCount === 0) throw AppError.notFound('Budget not found');
  res.status(204).end();
}

export async function status(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const monthStart = startOfMonth();
  const nextStart = startOfNextMonth();

  const budgets = await Budget.find({ userId }).lean();
  if (budgets.length === 0) {
    res.json({ month: monthStart.toISOString(), items: [] });
    return;
  }

  const catIds = budgets.map((b) => b.categoryId);

  const spendAgg = await Transaction.aggregate<{ _id: Types.ObjectId; spent: number }>([
    {
      $match: {
        userId,
        type: 'expense',
        categoryId: { $in: catIds },
        date: { $gte: monthStart, $lt: nextStart },
      },
    },
    { $group: { _id: '$categoryId', spent: { $sum: '$amount' } } },
  ]);

  const spentByCat = new Map(spendAgg.map((s) => [String(s._id), s.spent]));

  const items = budgets.map((b) => {
    const spent = spentByCat.get(String(b.categoryId)) ?? 0;
    const limit = b.monthlyLimit;
    const ratio = limit === 0 ? 0 : spent / limit;
    return {
      id: String(b._id),
      categoryId: String(b.categoryId),
      monthlyLimit: limit,
      spent,
      remaining: Math.max(limit - spent, 0),
      ratio,
      status: ratio >= 1 ? 'over' : ratio >= 0.85 ? 'warn' : 'ok',
    };
  });

  res.json({ month: monthStart.toISOString(), items });
}
