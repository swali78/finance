import { Schema, model, InferSchemaType, Types } from 'mongoose';

const recurringRuleSchema = new Schema(
  {
    userId: { type: Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    name: { type: String, required: true, trim: true },
    type: { type: String, enum: ['income', 'expense'], required: true },
    amount: { type: Number, required: true, min: 0 },
    categoryId: { type: Schema.Types.ObjectId, ref: 'Category', required: true },
    account: { type: String, default: 'Main Ledger' },
    note: { type: String, default: '' },
    cadence: { type: String, enum: ['daily', 'weekly', 'monthly', 'yearly'], required: true },
    anchorDate: { type: Date, required: true }, // used to derive day-of-month / weekday
    nextRunAt: { type: Date, required: true, index: true },
    lastRunAt: { type: Date, default: null },
    active: { type: Boolean, default: true },
  },
  { timestamps: true },
);

export type RecurringRuleDoc = InferSchemaType<typeof recurringRuleSchema> & { _id: Types.ObjectId };
export const RecurringRule = model('RecurringRule', recurringRuleSchema);
