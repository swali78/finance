import { Router } from 'express';
import { requireAuth } from '../../middleware/auth';
import { asyncHandler } from '../../utils/asyncHandler';
import { dashboard, monthlyReport } from './insights.controller';

export const insightsRouter: Router = Router();

insightsRouter.use(requireAuth);

insightsRouter.get('/dashboard', asyncHandler(dashboard));
insightsRouter.get('/monthly', asyncHandler(monthlyReport));
