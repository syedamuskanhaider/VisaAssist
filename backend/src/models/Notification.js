const mongoose = require('mongoose');

const notificationSchema = new mongoose.Schema(
  {
    recipientUserId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
    recipientRole: {
      type: String,
      enum: ['ALL', 'CONSULTANT', 'CLIENT'],
      default: 'ALL',
    },
    applicationId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'VisaApplication',
      default: null,
    },
    type: {
      type: String,
      required: true,
      default: 'GENERAL',
    },
    title: { type: String, required: true },
    urduTitle: { type: String, default: '' },
    body: { type: String, required: true },
    urduBody: { type: String, default: '' },
    isRead: { type: Boolean, default: false },
  },
  {
    timestamps: true,
  }
);

const Notification = mongoose.model('Notification', notificationSchema);
module.exports = Notification;
