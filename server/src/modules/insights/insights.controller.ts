import { Request, Response } from 'express';
import { z } from 'zod';
import { dashboardSnapshot, monthly } from '../../services/insights.service';

const monthSchema = z.object({ month: z.string().regex(/^\d{4}-\d{2}$/) });

export async function dashboard(req: Request, res: Response) {
  const data = await dashboardSnapshot(req.user!.userId);
  res.json(data);
}

export async function monthlyReport(req: Request, res: Response) {
  const { month } = monthSchema.parse(req.query);
  const data = await monthly(req.user!.userId, month);
  res.json(data);
}
