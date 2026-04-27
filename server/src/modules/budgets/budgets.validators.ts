import { z } from 'zod';

const objectId = z.string().regex(/^[0-9a-fA-F]{24}$/);

export const createSchema = z.object({
  categoryId: objectId,
  monthlyLimit: z.number().nonnegative().max(1_000_000_000),
  rollover: z.boolean().optional(),
});

export const updateSchema = z.object({
  monthlyLimit: z.number().nonnegative().max(1_000_000_000).optional(),
  rollover: z.boolean().optional(),
});

export const idParamSchema = z.object({ id: objectId });
