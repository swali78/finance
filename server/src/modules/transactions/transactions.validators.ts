import { z } from 'zod';

const objectId = z.string().regex(/^[0-9a-fA-F]{24}$/, 'Invalid id');

export const listQuerySchema = z.object({
  from: z.coerce.date().optional(),
  to: z.coerce.date().optional(),
  categoryId: objectId.optional(),
  type: z.enum(['income', 'expense']).optional(),
  q: z.string().trim().min(1).max(200).optional(),
  limit: z.coerce.number().int().min(1).max(200).default(50),
  cursor: z.string().optional(), // ISO date cursor (older-than)
});

export const createSchema = z.object({
  type: z.enum(['income', 'expense']),
  amount: z.number().positive().max(1_000_000_000),
  categoryId: objectId,
  date: z.coerce.date(),
  note: z.string().max(500).optional(),
  account: z.string().max(80).optional(),
});

export const updateSchema = createSchema.partial();

export const idParamSchema = z.object({ id: objectId });

export type ListQuery = z.infer<typeof listQuerySchema>;
export type CreateInput = z.infer<typeof createSchema>;
export type UpdateInput = z.infer<typeof updateSchema>;
