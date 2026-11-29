const mongoose = require('mongoose');

// The 7 workflow stages standard to Visa Assist EU Applications
const defaultWorkflowStages = [
  {
    stageKey: 'FILE_CHECKING',
    title: 'File Checking',
    urduTitle: 'فائل چیکنگ',
    status: 'IN_PROGRESS',
    notes: 'Initial document completeness and consistency check.',
  },
  {
    stageKey: 'NOTARY_PUBLIC_STAMP',
    title: 'Notary Public Stamp',
    urduTitle: 'نوٹری پبلک اسٹیمپ',
    status: 'PENDING',
    notes: 'Lawyer notary affirmation for educational/civil certificates.',
  },
  {
    stageKey: 'MOFA_GENERAL_ATTESTATION',
    title: 'MOFA General Attestation',
    urduTitle: 'وزارت خارجہ تصدیق',
    status: 'PENDING',
    notes: 'Ministry of Foreign Affairs authentication.',
  },
  {
    stageKey: 'APOSTILLE_ATTESTATION',
    title: 'Apostille Attestation',
    urduTitle: 'اپوسٹائل تصدیق',
    status: 'PENDING',
    notes: 'Hague Apostille seal for recognized EU member states.',
  },
  {
    stageKey: 'TRANSLATION',
    title: 'Translation',
    urduTitle: 'ترجمہ (ٹرانسلیشن)',
    status: 'PENDING',
    notes: 'Certified German / Italian / French / EU official language translation.',
  },
  {
    stageKey: 'FILE_PREPARATION',
    title: 'File Preparation',
    urduTitle: 'فائل تیاری',
    status: 'PENDING',
    notes: 'SOP, Financial Bank Statements, and Embassy appointment dossier.',
  },
  {
    stageKey: 'COMPLETION',
    title: 'Completion',
    urduTitle: 'تکمیل (فائنل جمع)',
    status: 'PENDING',
    notes: 'Embassy submission readiness and final file dispatch.',
  },
];

const stageSchema = new mongoose.Schema({
  stageKey: {
    type: String,
    enum: [
      'FILE_CHECKING',
      'NOTARY_PUBLIC_STAMP',
      'MOFA_GENERAL_ATTESTATION',
      'APOSTILLE_ATTESTATION',
      'TRANSLATION',
      'FILE_PREPARATION',
      'COMPLETION',
    ],
    required: true,
  },
  title: { type: String, required: true },
  urduTitle: { type: String, required: true },
  status: {
    type: String,
    enum: ['PENDING', 'IN_PROGRESS', 'COMPLETED', 'BLOCKED'],
    default: 'PENDING',
  },
  notes: { type: String, default: '' },
  updatedAt: { type: Date, default: Date.now },
  updatedBy: { type: String, default: '' },
});

const stageHistorySchema = new mongoose.Schema({
  stageKey: { type: String, required: true },
  fromStatus: { type: String },
  toStatus: { type: String },
  notes: { type: String },
  changedBy: { type: String },
  changedAt: { type: Date, default: Date.now },
});

const visaApplicationSchema = new mongoose.Schema(
  {
    caseCode: {
      type: String,
      unique: true,
      required: true,
    },
    clientId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    clientName: { type: String },
    clientEmail: { type: String },
    category: {
      type: String,
      enum: ['Study Visa', 'Visit Visa', 'Family Reunion', 'Work Visa'],
      default: 'Study Visa',
    },
    destinationCountry: {
      type: String,
      required: true,
      default: 'Germany',
    },
    currentStageKey: {
      type: String,
      enum: [
        'FILE_CHECKING',
        'NOTARY_PUBLIC_STAMP',
        'MOFA_GENERAL_ATTESTATION',
        'APOSTILLE_ATTESTATION',
        'TRANSLATION',
        'FILE_PREPARATION',
        'COMPLETION',
      ],
      default: 'FILE_CHECKING',
    },
    assignedConsultantIds: [
      {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
      },
    ],
    stages: {
      type: [stageSchema],
      default: () => defaultWorkflowStages.map((s) => ({ ...s })),
    },
    stageHistory: [stageHistorySchema],
  },
  {
    timestamps: true,
  }
);

const VisaApplication = mongoose.model('VisaApplication', visaApplicationSchema);
module.exports = { VisaApplication, defaultWorkflowStages };
