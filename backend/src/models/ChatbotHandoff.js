const mongoose = require('mongoose');

const chatbotHandoffSchema = new mongoose.Schema(
  {
    applicationId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'VisaApplication',
      required: true,
    },
    clientId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    clientName: { type: String, required: true },
    userQuery: { type: String, required: true },
    contextSummary: { type: String, default: '' },
    isResolved: { type: Boolean, default: false },
    assignedConsultantName: { type: String, default: null },
    resolutionNotes: { type: String, default: null },
  },
  {
    timestamps: true,
  }
);

const ChatbotHandoff = mongoose.model('ChatbotHandoff', chatbotHandoffSchema);
module.exports = ChatbotHandoff;
