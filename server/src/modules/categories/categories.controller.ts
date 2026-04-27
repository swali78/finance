import { Request, Response } from 'express';
import { Types } from 'mongoose';
import { Category } from '../../models/Category';
import { Transaction } from '../../models/Transaction';
import { AppError } from '../../utils/AppError';

function serialize(c: any) {
  return {
    id: String(c._id),
    name: c.name,
    kind: c.kind,
    icon: c.icon,
    isSystem: c.isSystem,
    archived: Boolean(c.archivedAt),
  };
}

export async function list(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const docs = await Category.find({ userId }).sort({ isSystem: -1, name: 1 }).lean();
  res.json({
    items: docs.map((d) =>
      serialize({
        _id: d._id,
        name: d.name,
        kind: d.kind,
        icon: d.icon,
        isSystem: d.isSystem,
        archivedAt: d.archivedAt,
      }),
    ),
  });
}

export async function create(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const doc = await Category.create({ ...req.body, userId, isSystem: false });
  res.status(201).json(serialize(doc.toObject()));
}

export async function update(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const body = req.body as { name?: string; icon?: string; archived?: boolean };
  const $set: Record<string, unknown> = {};
  if (body.name !== undefined) $set.name = body.name;
  if (body.icon !== undefined) $set.icon = body.icon;
  if (body.archived !== undefined) $set.archivedAt = body.archived ? new Date() : null;

  const doc = await Category.findOneAndUpdate(
    { _id: req.params.id, userId },
    { $set },
    { new: true, runValidators: true },
  );
  if (!doc) throw AppError.notFound('Category not found');
  res.json(serialize(doc.toObject()));
}

export async function remove(req: Request, res: Response) {
  const userId = new Types.ObjectId(req.user!.userId);
  const cat = await Category.findOne({ _id: req.params.id, userId });
  if (!cat) throw AppError.notFound('Category not found');
  if (cat.isSystem) throw AppError.forbidden('System categories cannot be deleted — archive instead.');

  const inUse = await Transaction.countDocuments({ userId, categoryId: cat._id });
  if (inUse > 0) {
    cat.archivedAt = new Date();
    await cat.save();
    res.json(serialize(cat.toObject()));
    return;
  }

  await cat.deleteOne();
  res.status(204).end();
}
