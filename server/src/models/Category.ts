import { Schema, model, InferSchemaType, Types } from 'mongoose';

const categorySchema = new Schema(
  {
    userId: { type: Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    name: { type: String, required: true, trim: true },
    kind: { type: String, enum: ['income', 'expense'], required: true },
    icon: { type: String, default: 'square.grid.2x2' }, // SF Symbol
    isSystem: { type: Boolean, default: false },
    archivedAt: { type: Date, default: null },
  },
  { timestamps: true },
);

categorySchema.index({ userId: 1, name: 1, kind: 1 }, { unique: true });

export type CategoryDoc = InferSchemaType<typeof categorySchema> & { _id: Types.ObjectId };
export const Category = model('Category', categorySchema);

export const SYSTEM_CATEGORIES: Array<{ name: string; kind: 'income' | 'expense'; icon: string }> = [
  { name: 'Salary',        kind: 'income',  icon: 'dollarsign.circle' },
  { name: 'Dividends',     kind: 'income',  icon: 'chart.line.uptrend.xyaxis' },
  { name: 'Other Income',  kind: 'income',  icon: 'plus.circle' },
  { name: 'Food',          kind: 'expense', icon: 'fork.knife' },
  { name: 'Dining',        kind: 'expense', icon: 'cup.and.saucer' },
  { name: 'Travel',        kind: 'expense', icon: 'airplane' },
  { name: 'Housing',       kind: 'expense', icon: 'house' },
  { name: 'Bills',         kind: 'expense', icon: 'bolt' },
  { name: 'Tech',          kind: 'expense', icon: 'desktopcomputer' },
  { name: 'Entertainment', kind: 'expense', icon: 'tv' },
  { name: 'Health',        kind: 'expense', icon: 'heart' },
  { name: 'Other',         kind: 'expense', icon: 'square.grid.2x2' },
];
