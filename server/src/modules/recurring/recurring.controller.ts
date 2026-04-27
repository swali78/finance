import { Request, Response } from 'express';
import { Types } from 'mongoose';
import { RecurringRule } from '../../models/RecurringRule';
import { Category } from '../../models/Category';
import { AppError } from '../../utils/AppError';
import { computeNextRun } from '../../services/recurring.service';

function serialize(r: any) {
  return {
    id: String(r._id),
    name: r.name,
    type: r.type,
    amount: r.amount,
    categoryId: String(r.categoryId),
    account: r.account,
    note: r.note,
    cadence: r.cadence,
    anchorDate: r.anchorDate.toISOString(),
    nextRunAt: r.nextRunAt.toISOString(),
    lastRunAt: r.lastRunAt ? r.lastRunAt.toISOString() : null,
    active: r.active,
  };
}

export async function list(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const docs = await RecurringRule.find({ userId }).sort({ nextRunAt: 1 }).lean();
  res.json({
    items: docs.map((d) =>
      serialize({
        _id: d._id,
        name: d.name,
        type: d.type,
        amount: d.amount,
        categoryId: d.categoryId,
        account: d.account,
        note: d.note,
        cadence: d.cadence,
        anchorDate: d.anchorDate,
        nextRunAt: d.nextRunAt,
        lastRunAt: d.lastRunAt,
        active: d.active,
      }),
    ),
  });
}

export async function create(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const cat = await Category.findOne({ _id: req.body.categoryId, userId });
  if (!cat) throw AppError.badRequest('Category not found');

  const anchor: Date = req.body.anchorDate;
  const nextRunAt = anchor <= new Date() ? computeNextRun(req.body.cadence, anchor) : anchor;

  const doc = await RecurringRule.create({
    ...req.body,
    userId,
    nextRunAt,
    active: true,
  });
  res.status(201).json(serialize(doc.toObject()));
}

export async function update(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const doc = await RecurringRule.findOneAndUpdate(
    { _id: req.params.id, userId },
    { $set: req.body },
    { new: true, runValidators: true },
  );
  if (!doc) throw AppError.notFound('Rule not found');
  res.json(serialize(doc.toObject()));
}

export async function remove(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const r = await RecurringRule.deleteOne({ _id: req.params.id, userId });
  if (r.deletedCount === 0) throw AppError.notFound('Rule not found');
  res.status(204).end();
}
