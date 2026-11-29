const mongoose = require('mongoose');

const documentVersionSchema = new mongoose.Schema({
  versionNumber: { type: Number, required: true },
  fileName: { type: String, required: true },
  fileUrl: { type: String, default: '' },
  fileSizeLabel: { type: String, default: '1.2 MB' },
  mimeType: { type: String, default: 'application/pdf' },
  s3Key: { type: String, default: '' },
  uploadedAt: { type: Date, default: Date.now },
  uploadedBy: { type: String, default: '' },
});

const voiceCommentSchema = new mongoose.Schema({
  authorId: { type: String, required: true },
  authorName: { type: String, required: true },
  authorRole: { type: String, enum: ['Consultant', 'Client'], default: 'Consultant' },
  audioUrl: { type: String, default: '' },
  durationSeconds: { type: Number, default: 0 },
  caption: { type: String, default: '' },
  createdAt: { type: Date, default: Date.now },
});

const extractedFieldsSchema = new mongoose.Schema({
  docType: { type: String },
  docLabel: { type: String },
  fullName: { type: String },
  fatherOrSpouseName: { type: String },
  dateOfBirth: { type: String },
  identityNumber: { type: String },
  issueOrExpiryDate: { type: String },
});

const documentSchema = new mongoose.Schema(
  {
    applicationId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'VisaApplication',
      required: true,
    },
    docType: {
      type: String,
      enum: [
        'BIRTH_CERTIFICATE',
        'NIKKAH_NAMA',
        'FRC',
        'ID_CARD',
        'PASSPORT',
        'SUPPORTING',
      ],
      required: true,
    },
    title: { type: String, required: true },
    urduTitle: { type: String, default: '' },
    isRequired: { type: Boolean, default: true },
    status: {
      type: String,
      enum: ['UPLOADED', 'AI_PRE_SCREENED', 'NEEDS_CORRECTION', 'APPROVED'],
      default: 'UPLOADED',
    },
    currentVersion: { type: Number, default: 1 },
    uploadedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
    },
    versions: [documentVersionSchema],
    voiceComments: [voiceCommentSchema],
    extractedFields: extractedFieldsSchema,
    remarks: { type: String, default: '' },
  },
  {
    timestamps: true,
  }
);

const VisaDocument = mongoose.model('VisaDocument', documentSchema);
module.exports = VisaDocument;
