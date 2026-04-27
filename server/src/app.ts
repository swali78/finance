import express, { Application } from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import { env } from './config/env';
import { errorHandler, notFoundHandler } from './middleware/error';
import { authRouter } from './modules/auth/auth.routes';
import { transactionsRouter } from './modules/transactions/transactions.routes';
import { categoriesRouter } from './modules/categories/categories.routes';
import { budgetsRouter } from './modules/budgets/budgets.routes';
import { goalsRouter } from './modules/goals/goals.routes';
import { recurringRouter } from './modules/recurring/recurring.routes';
import { insightsRouter } from './modules/insights/insights.routes';
import { exportRouter } from './modules/export/export.routes';

export function createApp(): Application {
  const app = express();

  app.use(helmet());
  app.use(
    cors({
      origin: env.allowedOrigins.length === 0 ? true : env.allowedOrigins,
      credentials: true,
    }),
  );
  app.use(express.json({ limit: '1mb' }));
  if (env.NODE_ENV !== 'test') app.use(morgan('dev'));

  app.get('/health', (_req, res) => {
    res.json({ status: 'ok', name: 'finflow-api', time: new Date().toISOString() });
  });

  app.use('/auth', authRouter);
  app.use('/transactions', transactionsRouter);
  app.use('/categories', categoriesRouter);
  app.use('/budgets', budgetsRouter);
  app.use('/goals', goalsRouter);
  app.use('/recurring', recurringRouter);
  app.use('/insights', insightsRouter);
  app.use('/export', exportRouter);

  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}
