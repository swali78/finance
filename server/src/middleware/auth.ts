import { NextFunction, Request, Response } from 'express';
import { AppError } from '../utils/AppError';
import { verifyJwt, JWTPayload } from '../utils/jwt';

declare module 'express-serve-static-core' {
  interface Request {
    user?: JWTPayload;
  }
}

export function requireAuth(req: Request, _res: Response, next: NextFunction): void {
  const header = req.header('authorization') ?? req.header('Authorization');
  if (!header || !header.startsWith('Bearer ')) {
    throw AppError.unauthorized('Missing bearer token');
  }
  const token = header.slice('Bearer '.length).trim();
  try {
    req.user = verifyJwt(token);
    next();
  } catch {
    throw AppError.unauthorized('Invalid or expired token');
  }
}
