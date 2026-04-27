import { z } from 'zod';

const objectId = z.string().regex(/^[0-9a-fA-F]{24}$/);

export const createSchema = z.object({
  name: z.string().min(1).max(80),
  targetAmount: z.number().positive().max(1_000_000_000),
  currentAmount: z.number().nonnegative().optional(),
  targetDate: z.coerce.date().optional(),
  note: z.string().max(500).optional(),
});

export const updateSchema = createSchema.partial().extend({ archived: z.boolean().optional() });

export const contributeSchema = z.object({
  amount: z.number().positive().max(1_000_000_000),
});

export const idParamSchema = z.object({ id: objectId });
