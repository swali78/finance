import { Schema, model, InferSchemaType, Types } from 'mongoose';

const userSchema = new Schema(
  {
    email: { type: String, required: true, unique: true, lowercase: true, trim: true, index: true },
    passwordHash: { type: String, required: true },
    name: { type: String, required: true, trim: true },
    baseCurrency: { type: String, default: 'USD' },
    taxJurisdiction: { type: String, default: 'US' },
    preferences: {
      biometricEnabled: { type: Boolean, default: false },
      hapticsEnabled: { type: Boolean, default: true },
      refreshIntervalMinutes: { type: Number, default: 15 },
    },
  },
  { timestamps: true },
);

export type UserDoc = InferSchemaType<typeof userSchema> & { _id: Types.ObjectId };
export const User = model('User', userSchema);
