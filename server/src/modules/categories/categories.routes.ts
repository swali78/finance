import { Router } from 'express';
import { requireAuth } from '../../middleware/auth';
import { validate } from '../../middleware/validate';
import { asyncHandler } from '../../utils/asyncHandler';
import { createSchema, idParamSchema, updateSchema } from './categories.validators';
import { create, list, remove, update } from './categories.controller';

export const categoriesRouter: Router = Router();

categoriesRouter.use(requireAuth);

categoriesRouter.get('/', asyncHandler(list));
categoriesRouter.post('/', validate(createSchema), asyncHandler(create));
categoriesRouter.patch(
  '/:id',
  validate(idParamSchema, 'params'),
  validate(updateSchema),
  asyncHandler(update),
);
categoriesRouter.delete('/:id', validate(idParamSchema, 'params'), asyncHandler(remove));
