const mongoose = require('mongoose');

const appointmentSchema = new mongoose.Schema(
  {
    applicationId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'VisaApplication',
      required: true,
    },
    title: { type: String, required: true },
    authority: { type: String, default: 'MOFA Islamabad' },
    status: {
      type: String,
      enum: ['NOT_SCHEDULED', 'SCHEDULED', 'COMPLETED', 'CANCELLED'],
      default: 'NOT_SCHEDULED',
    },
    scheduledAt: { type: Date, default: null },
    location: { type: String, default: 'Islamabad, Pakistan' },
    notes: { type: String, default: '' },
    requirements: [{ type: String }],
  },
  {
    timestamps: true,
  }
);

const Appointment = mongoose.model('Appointment', appointmentSchema);
module.exports = Appointment;
