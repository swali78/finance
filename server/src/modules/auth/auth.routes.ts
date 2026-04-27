import { Router } from 'express';
import { z } from 'zod';
import { validate } from '../../middleware/validate';
import { requireAuth } from '../../middleware/auth';
import { asyncHandler } from '../../utils/asyncHandler';
import { login, me, signup, updateMe } from './auth.controller';
import { loginSchema, signupSchema } from './auth.validators';

const updateMeSchema = z.object({
  name: z.string().min(1).max(80).optional(),
  baseCurrency: z.string().min(3).max(6).optional(),
  taxJurisdiction: z.string().min(2).max(80).optional(),
  preferences: z
    .object({
      biometricEnabled: z.boolean().optional(),
      hapticsEnabled: z.boolean().optional(),
      refreshIntervalMinutes: z.number().int().min(1).max(1440).optional(),
    })
    .optional(),
});

export const authRouter: Router = Router();

authRouter.post('/signup', validate(signupSchema), asyncHandler(signup));
authRouter.post('/login', validate(loginSchema), asyncHandler(login));
authRouter.get('/me', requireAuth, asyncHandler(me));
authRouter.patch('/me', requireAuth, validate(updateMeSchema), asyncHandler(updateMe));
