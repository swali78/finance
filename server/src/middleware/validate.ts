import { NextFunction, Request, Response } from 'express';
import { ZodSchema } from 'zod';

type Part = 'body' | 'query' | 'params';

export const validate =
  <T>(schema: ZodSchema<T>, part: Part = 'body') =>
  (req: Request, _res: Response, next: NextFunction) => {
    const data = schema.parse(req[part]);
    // Replace with parsed (coerced) data so downstream handlers get typed values.
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    (req as any)[part] = data;
    next();
  };
