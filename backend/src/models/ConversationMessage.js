const mongoose = require('mongoose');

const conversationMessageSchema = new mongoose.Schema(
  {
    applicationId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'VisaApplication',
      required: true,
    },
    senderId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    senderName: { type: String, required: true },
    senderRole: {
      type: String,
      enum: ['Consultant', 'Client', 'System'],
      default: 'Client',
    },
    type: {
      type: String,
      enum: ['TEXT', 'VOICE', 'FILE', 'CHATBOT_HANDOFF'],
      default: 'TEXT',
    },
    text: { type: String, default: '' },
    language: {
      type: String,
      enum: ['EN', 'UR'],
      default: 'EN',
    },
    voiceUrl: { type: String, default: null },
    voiceDurationSeconds: { type: Number, default: null },
    attachmentUrl: { type: String, default: null },
    attachmentName: { type: String, default: null },
    isRead: { type: Boolean, default: false },
    readByIds: [{ type: String }],
  },
  {
    timestamps: { createdAt: 'sentAt', updatedAt: 'updatedAt' },
  }
);

const ConversationMessage = mongoose.model('ConversationMessage', conversationMessageSchema);
module.exports = ConversationMessage;
