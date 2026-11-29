const mongoose = require('mongoose');

const discrepancySchema = new mongoose.Schema({
  fieldKey: { type: String },
  description: { type: String },
  urduDescription: { type: String },
  severity: { type: String, enum: ['WARNING', 'CRITICAL', 'INFO'], default: 'WARNING' },
  involvedDocTypes: [{ type: String }],
  suggestion: { type: String },
});

const aiVerificationReportSchema = new mongoose.Schema(
  {
    applicationId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'VisaApplication',
      required: true,
    },
    caseCode: { type: String },
    clientName: { type: String },
    overallStatus: {
      type: String,
      enum: ['VERIFIED_CLEAN', 'DISCREPANCIES_DETECTED', 'CRITICAL_MISMATCH', 'PENDING_DOCUMENTS'],
      default: 'DISCREPANCIES_DETECTED',
    },
    overallConfidence: { type: Number, default: 0.95 },
    discrepancies: [discrepancySchema],
    extractedSummary: { type: mongoose.Schema.Types.Mixed, default: {} },
    aiExplanation: { type: String, default: '' },
    urduExplanation: { type: String, default: '' },
    consultantNotes: { type: String, default: '' },
    consultantDecision: {
      type: String,
      enum: ['PENDING_REVIEW', 'APPROVED', 'CORRECTION_REQUESTED'],
      default: 'PENDING_REVIEW',
    },
    isVisibleToClient: { type: Boolean, default: false },
    reviewedByName: { type: String, default: null },
    reviewedAt: { type: Date, default: null },
  },
  {
    timestamps: true,
  }
);

const AiVerificationReport = mongoose.model('AiVerificationReport', aiVerificationReportSchema);
module.exports = AiVerificationReport;
