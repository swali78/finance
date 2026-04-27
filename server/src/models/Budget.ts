import { Schema, model, InferSchemaType, Types } from 'mongoose';

const budgetSchema = new Schema(
  {
    userId: { type: Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    categoryId: { type: Schema.Types.ObjectId, ref: 'Category', required: true },
    monthlyLimit: { type: Number, required: true, min: 0 },
    rollover: { type: Boolean, default: false },
  },
  { timestamps: true },
);

budgetSchema.index({ userId: 1, categoryId: 1 }, { unique: true });

export type BudgetDoc = InferSchemaType<typeof budgetSchema> & { _id: Types.ObjectId };
export const Budget = model('Budget', budgetSchema);
