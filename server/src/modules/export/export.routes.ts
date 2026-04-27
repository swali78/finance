import { Router, Request, Response } from 'express';
import { Types } from 'mongoose';
import { requireAuth } from '../../middleware/auth';
import { asyncHandler } from '../../utils/asyncHandler';
import { Transaction } from '../../models/Transaction';
import { Category } from '../../models/Category';
import { csvRow } from '../../utils/csv';

export const exportRouter: Router = Router();

exportRouter.use(requireAuth);

exportRouter.get(
  '/transactions.csv',
  asyncHandler(async (req: Request, res: Response) => {
    const userId = new Types.ObjectId(req.user!.userId);

    const filter: Record<string, unknown> = { userId };
    if (req.query.from || req.query.to) {
      const range: Record<string, Date> = {};
      if (req.query.from) range.$gte = new Date(String(req.query.from));
      if (req.query.to) range.$lte = new Date(String(req.query.to));
      filter.date = range;
    }

    const cats = await Category.find({ userId }).lean();
    const catMap = new Map(cats.map((c) => [String(c._id), c.name]));

    res.setHeader('Content-Type', 'text/csv; charset=utf-8');
    res.setHeader(
      'Content-Disposition',
      `attachment; filename="finflow-transactions-${new Date().toISOString().slice(0, 10)}.csv"`,
    );

    res.write(csvRow(['date', 'type', 'amount', 'category', 'account', 'note']));

    const cursor = Transaction.find(filter).sort({ date: -1 }).cursor();
    for await (const t of cursor) {
      res.write(
        csvRow([
          t.date.toISOString(),
          t.type,
          t.amount,
          catMap.get(String(t.categoryId)) ?? '',
          t.account ?? '',
          t.note ?? '',
        ]),
      );
    }
    res.end();
  }),
);
