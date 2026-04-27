import { Router } from 'express';
import { requireAuth } from '../../middleware/auth';
import { validate } from '../../middleware/validate';
import { asyncHandler } from '../../utils/asyncHandler';
import {
  createSchema,
  idParamSchema,
  listQuerySchema,
  updateSchema,
} from './transactions.validators';
import { create, getOne, list, remove, update } from './transactions.controller';

export const transactionsRouter: Router = Router();

transactionsRouter.use(requireAuth);

transactionsRouter.get('/', validate(listQuerySchema, 'query'), asyncHandler(list));
transactionsRouter.post('/', validate(createSchema), asyncHandler(create));
transactionsRouter.get('/:id', validate(idParamSchema, 'params'), asyncHandler(getOne));
transactionsRouter.patch(
  '/:id',
  validate(idParamSchema, 'params'),
  validate(updateSchema),
  asyncHandler(update),
);
transactionsRouter.delete('/:id', validate(idParamSchema, 'params'), asyncHandler(remove));
