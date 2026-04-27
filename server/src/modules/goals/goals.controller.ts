import { Request, Response } from 'express';
import { Types } from 'mongoose';
import { Goal } from '../../models/Goal';
import { AppError } from '../../utils/AppError';

function serialize(g: any) {
  return {
    id: String(g._id),
    name: g.name,
    targetAmount: g.targetAmount,
    currentAmount: g.currentAmount,
    targetDate: g.targetDate ? g.targetDate.toISOString() : null,
    note: g.note,
    archived: Boolean(g.archivedAt),
    progress: g.targetAmount === 0 ? 0 : Math.min(g.currentAmount / g.targetAmount, 1),
  };
}

export async function list(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const docs = await Goal.find({ userId, archivedAt: null }).sort({ createdAt: -1 }).lean();
  res.json({ items: docs.map((d) => serialize(d)) });
}

export async function create(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const doc = await Goal.create({ ...req.body, userId });
  res.status(201).json(serialize(doc.toObject()));
}

export async function update(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const body = req.body as Record<string, unknown>;
  const $set: Record<string, unknown> = { ...body };
  if (body.archived !== undefined) {
    $set.archivedAt = body.archived ? new Date() : null;
    delete $set.archived;
  }

  const doc = await Goal.findOneAndUpdate(
    { _id: req.params.id, userId },
    { $set },
    { new: true, runValidators: true },
  );
  if (!doc) throw AppError.notFound('Goal not found');
  res.json(serialize(doc.toObject()));
}

export async function remove(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const r = await Goal.deleteOne({ _id: req.params.id, userId });
  if (r.deletedCount === 0) throw AppError.notFound('Goal not found');
  res.status(204).end();
}

export async function contribute(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const amount = (req.body as { amount: number }).amount;
  const doc = await Goal.findOneAndUpdate(
    { _id: req.params.id, userId },
    { $inc: { currentAmount: amount } },
    { new: true },
  );
  if (!doc) throw AppError.notFound('Goal not found');
  res.json(serialize(doc.toObject()));
}
