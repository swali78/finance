import { Router } from 'express';
import { requireAuth } from '../../middleware/auth';
import { validate } from '../../middleware/validate';
import { asyncHandler } from '../../utils/asyncHandler';
import { createSchema, idParamSchema, updateSchema } from './budgets.validators';
import { create, list, remove, status, update } from './budgets.controller';

export const budgetsRouter: Router = Router();

budgetsRouter.use(requireAuth);

budgetsRouter.get('/status', asyncHandler(status));
budgetsRouter.get('/', asyncHandler(list));
budgetsRouter.post('/', validate(createSchema), asyncHandler(create));
budgetsRouter.patch(
  '/:id',
  validate(idParamSchema, 'params'),
  validate(updateSchema),
  asyncHandler(update),
);
budgetsRouter.delete('/:id', validate(idParamSchema, 'params'), asyncHandler(remove));
