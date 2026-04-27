import { Schema, model, InferSchemaType, Types } from 'mongoose';

const goalSchema = new Schema(
  {
    userId: { type: Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    name: { type: String, required: true, trim: true },
    targetAmount: { type: Number, required: true, min: 0 },
    currentAmount: { type: Number, default: 0, min: 0 },
    targetDate: { type: Date, default: null },
    note: { type: String, default: '' },
    archivedAt: { type: Date, default: null },
  },
  { timestamps: true },
);

export type GoalDoc = InferSchemaType<typeof goalSchema> & { _id: Types.ObjectId };
export const Goal = model('Goal', goalSchema);
