import { z } from 'zod';

const objectId = z.string().regex(/^[0-9a-fA-F]{24}$/);

export const createSchema = z.object({
  name: z.string().min(1).max(40).trim(),
  kind: z.enum(['income', 'expense']),
  icon: z.string().min(1).max(60).optional(),
});

export const updateSchema = z.object({
  name: z.string().min(1).max(40).trim().optional(),
  icon: z.string().min(1).max(60).optional(),
  archived: z.boolean().optional(),
});

export const idParamSchema = z.object({ id: objectId });
