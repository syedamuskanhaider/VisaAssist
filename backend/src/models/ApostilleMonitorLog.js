const mongoose = require('mongoose');

const apostilleMonitorLogSchema = new mongoose.Schema(
  {
    applicationId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'VisaApplication',
      default: null,
    },
    portalUrl: {
      type: String,
      default: 'https://apostille.mofa.gov.pk/appointment',
    },
    slotAvailable: {
      type: Boolean,
      default: false,
    },
    statusMessage: {
      type: String,
      required: true,
    },
    checkedAt: {
      type: Date,
      default: Date.now,
    },
  },
  {
    timestamps: true,
  }
);

const ApostilleMonitorLog = mongoose.model('ApostilleMonitorLog', apostilleMonitorLogSchema);
module.exports = ApostilleMonitorLog;
