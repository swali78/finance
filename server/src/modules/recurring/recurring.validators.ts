import { z } from 'zod';

const objectId = z.string().regex(/^[0-9a-fA-F]{24}$/);

export const createSchema = z.object({
  name: z.string().min(1).max(80),
  type: z.enum(['income', 'expense']),
  amount: z.number().positive().max(1_000_000_000),
  categoryId: objectId,
  account: z.string().max(80).optional(),
  note: z.string().max(500).optional(),
  cadence: z.enum(['daily', 'weekly', 'monthly', 'yearly']),
  anchorDate: z.coerce.date(),
});

export const updateSchema = createSchema.partial().extend({
  active: z.boolean().optional(),
});

export const idParamSchema = z.object({ id: objectId });
