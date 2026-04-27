import { Router } from 'express';
import { requireAuth } from '../../middleware/auth';
import { validate } from '../../middleware/validate';
import { asyncHandler } from '../../utils/asyncHandler';
import { createSchema, idParamSchema, updateSchema } from './recurring.validators';
import { create, list, remove, update } from './recurring.controller';

export const recurringRouter: Router = Router();

recurringRouter.use(requireAuth);

recurringRouter.get('/', asyncHandler(list));
recurringRouter.post('/', validate(createSchema), asyncHandler(create));
recurringRouter.patch(
  '/:id',
  validate(idParamSchema, 'params'),
  validate(updateSchema),
  asyncHandler(update),
);
recurringRouter.delete('/:id', validate(idParamSchema, 'params'), asyncHandler(remove));
