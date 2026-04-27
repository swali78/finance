import { ErrorRequestHandler } from 'express';
import { ZodError } from 'zod';
import { AppError } from '../utils/AppError';
import { env } from '../config/env';

export const errorHandler: ErrorRequestHandler = (err, _req, res, _next) => {
  if (err instanceof AppError) {
    res.status(err.status).json({
      error: { code: err.code, message: err.message, details: err.details },
    });
    return;
  }

  if (err instanceof ZodError) {
    res.status(400).json({
      error: {
        code: 'validation_failed',
        message: 'Request failed validation.',
        details: err.flatten(),
      },
    });
    return;
  }

  // eslint-disable-next-line no-console
  if (env.NODE_ENV !== 'test') console.error('Unhandled error:', err);

  res.status(500).json({
    error: {
      code: 'internal_error',
      message:
        env.NODE_ENV === 'production'
          ? 'Something went wrong.'
          : (err as Error)?.message ?? 'Unknown error',
    },
  });
};

export const notFoundHandler = (_req: import('express').Request, res: import('express').Response) => {
  res.status(404).json({ error: { code: 'not_found', message: 'Route not found' } });
};
