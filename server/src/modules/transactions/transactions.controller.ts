import { Request, Response } from 'express';
import { Types } from 'mongoose';
import { Transaction } from '../../models/Transaction';
import { Category } from '../../models/Category';
import { AppError } from '../../utils/AppError';
import { CreateInput, ListQuery, UpdateInput } from './transactions.validators';

function serialize(t: {
  _id: unknown;
  userId: unknown;
  type: string;
  amount: number;
  categoryId: unknown;
  date: Date;
  note?: string;
  account?: string;
  recurringRuleId?: unknown;
  goalId?: unknown;
  createdAt?: Date;
  updatedAt?: Date;
}) {
  return {
    id: String(t._id),
    type: t.type,
    amount: t.amount,
    categoryId: String(t.categoryId),
    date: t.date.toISOString(),
    note: t.note ?? '',
    account: t.account ?? 'Main Ledger',
    recurringRuleId: t.recurringRuleId ? String(t.recurringRuleId) : null,
    goalId: t.goalId ? String(t.goalId) : null,
    createdAt: t.createdAt?.toISOString(),
    updatedAt: t.updatedAt?.toISOString(),
  };
}

export async function list(req: Request, res: Response) {
  const q = req.query as unknown as ListQuery;
  const userId = new Types.ObjectId(req.user!.userId);

  const filter: Record<string, unknown> = { userId };
  if (q.type) filter.type = q.type;
  if (q.categoryId) filter.categoryId = new Types.ObjectId(q.categoryId);
  if (q.from || q.to) {
    const range: Record<string, Date> = {};
    if (q.from) range.$gte = q.from;
    if (q.to) range.$lte = q.to;
    filter.date = range;
  }
  if (q.cursor) {
    filter.date = { ...(filter.date as object), $lt: new Date(q.cursor) };
  }
  if (q.q) {
    filter.note = { $regex: q.q, $options: 'i' };
  }

  const docs = await Transaction.find(filter).sort({ date: -1, _id: -1 }).limit(q.limit).lean();
  const nextCursor = docs.length === q.limit ? docs[docs.length - 1].date.toISOString() : null;

  res.json({
    items: docs.map((d) =>
      serialize({
        _id: d._id,
        userId: d.userId,
        type: d.type,
        amount: d.amount,
        categoryId: d.categoryId,
        date: d.date,
        note: d.note,
        account: d.account,
        recurringRuleId: d.recurringRuleId,
        goalId: d.goalId,
        createdAt: d.createdAt,
        updatedAt: d.updatedAt,
      }),
    ),
    nextCursor,
  });
}

async function ensureCategory(userId: Types.ObjectId, categoryId: string) {
  const cat = await Category.findOne({ _id: categoryId, userId });
  if (!cat) throw AppError.badRequest('Category not found');
  return cat;
}

export async function create(req: Request, res: Response) {
  const body = req.body as CreateInput;
  const userId = new Types.ObjectId(req.user!.userId);
  await ensureCategory(userId, body.categoryId);

  const doc = await Transaction.create({ ...body, userId });
  res.status(201).json(serialize(doc.toObject()));
}

export async function getOne(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const doc = await Transaction.findOne({ _id: req.params.id, userId });
  if (!doc) throw AppError.notFound('Transaction not found');
  res.json(serialize(doc.toObject()));
}

export async function update(req: Request, res: Response) {
  const body = req.body as UpdateInput;
  const userId = new Types.ObjectId(req.user!.userId);
  if (body.categoryId) await ensureCategory(userId, body.categoryId);

  const doc = await Transaction.findOneAndUpdate(
    { _id: req.params.id, userId },
    { $set: body },
    { new: true, runValidators: true },
  );
  if (!doc) throw AppError.notFound('Transaction not found');
  res.json(serialize(doc.toObject()));
}

export async function remove(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const result = await Transaction.deleteOne({ _id: req.params.id, userId });
  if (result.deletedCount === 0) throw AppError.notFound('Transaction not found');
  res.status(204).end();
}
