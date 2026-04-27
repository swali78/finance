import { Request, Response } from 'express';
import { User } from '../../models/User';
import { Category, SYSTEM_CATEGORIES } from '../../models/Category';
import { AppError } from '../../utils/AppError';
import { hashPassword, verifyPassword } from '../../utils/password';
import { signJwt } from '../../utils/jwt';
import { LoginInput, SignupInput } from './auth.validators';

function toPublicUser(u: any) {
  return {
    id: String(u._id),
    email: u.email,
    name: u.name,
    baseCurrency: u.baseCurrency,
    taxJurisdiction: u.taxJurisdiction,
    preferences: u.preferences || { biometricEnabled: false, hapticsEnabled: true, refreshIntervalMinutes: 15 },
  };
}

export async function signup(req: Request, res: Response) {
  const body = req.body as SignupInput;
  const existing = await User.findOne({ email: body.email.toLowerCase() });
  if (existing) throw AppError.conflict('Email already registered');

  const passwordHash = await hashPassword(body.password);
  const user = await User.create({
    email: body.email.toLowerCase(),
    passwordHash,
    name: body.name,
  });

  await Category.insertMany(
    SYSTEM_CATEGORIES.map((c) => ({ ...c, userId: user._id, isSystem: true })),
  );

  const token = signJwt({ userId: String(user._id), email: user.email });
  res.status(201).json({ token, user: toPublicUser(user) });
}

export async function login(req: Request, res: Response) {
  const body = req.body as LoginInput;
  const user = await User.findOne({ email: body.email.toLowerCase() });
  if (!user) throw AppError.unauthorized('Invalid credentials');

  const ok = await verifyPassword(body.password, user.passwordHash);
  if (!ok) throw AppError.unauthorized('Invalid credentials');

  const token = signJwt({ userId: String(user._id), email: user.email });
  res.json({ token, user: toPublicUser(user) });
}

export async function me(req: Request, res: Response) {
  const user = await User.findById(req.user!.userId);
  if (!user) throw AppError.notFound('User not found');
  res.json({ user: toPublicUser(user) });
}

export async function updateMe(req: Request, res: Response) {
  const user = await User.findByIdAndUpdate(
    req.user!.userId,
    { $set: req.body },
    { new: true, runValidators: true },
  );
  if (!user) throw AppError.notFound('User not found');
  res.json({ user: toPublicUser(user) });
}
