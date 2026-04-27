import { Schema, model, InferSchemaType, Types } from 'mongoose';

const transactionSchema = new Schema(
  {
    userId: { type: Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    type: { type: String, enum: ['income', 'expense'], required: true },
    amount: { type: Number, required: true, min: 0 },
    categoryId: { type: Schema.Types.ObjectId, ref: 'Category', required: true, index: true },
    date: { type: Date, required: true, index: true },
    note: { type: String, default: '', trim: true },
    account: { type: String, default: 'Main Ledger' },
    recurringRuleId: { type: Schema.Types.ObjectId, ref: 'RecurringRule', default: null },
    goalId: { type: Schema.Types.ObjectId, ref: 'Goal', default: null },
  },
  { timestamps: true },
);

transactionSchema.index({ userId: 1, date: -1 });
transactionSchema.index({ userId: 1, categoryId: 1, date: -1 });

export type TransactionDoc = InferSchemaType<typeof transactionSchema> & { _id: Types.ObjectId };
export const Transaction = model('Transaction', transactionSchema);
