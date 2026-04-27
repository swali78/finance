import { Router } from 'express';
import { requireAuth } from '../../middleware/auth';
import { validate } from '../../middleware/validate';
import { asyncHandler } from '../../utils/asyncHandler';
import {
  contributeSchema,
  createSchema,
  idParamSchema,
  updateSchema,
} from './goals.validators';
import { contribute, create, list, remove, update } from './goals.controller';

export const goalsRouter: Router = Router();

goalsRouter.use(requireAuth);

goalsRouter.get('/', asyncHandler(list));
goalsRouter.post('/', validate(createSchema), asyncHandler(create));
goalsRouter.patch(
  '/:id',
  validate(idParamSchema, 'params'),
  validate(updateSchema),
  asyncHandler(update),
);
goalsRouter.delete('/:id', validate(idParamSchema, 'params'), asyncHandler(remove));
goalsRouter.post(
  '/:id/contribute',
  validate(idParamSchema, 'params'),
  validate(contributeSchema),
  asyncHandler(contribute),
);
