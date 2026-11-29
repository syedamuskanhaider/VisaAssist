/**
 * Quick script: Add Aman Gujjar directly to MongoDB
 * Run: node src/utils/addAmanDirectly.js
 * 
 * This fixes the issue where Aman was added via local fallback
 * (not saved to DB). Now he will be in MongoDB with the exact
 * token/OTP shown in the app.
 */
require('dotenv').config();
const mongoose = require('mongoose');
const connectDB = require('../config/db');
const { User, VisaApplication } = require('../models');

const addAman = async () => {
  try {
    await connectDB();
    console.log('[Fix] Connected to MongoDB...');

    // Check if Aman already exists
    const existing = await User.findOne({ email: 'aman@gmail.com' });
    if (existing) {
      console.log('[Fix] Aman already exists in DB:');
      console.log('  isActive:', existing.isActive);
      console.log('  inviteToken:', existing.inviteToken);
      console.log('  inviteOtp:', existing.inviteOtp);
      
      if (existing.isActive) {
        console.log('[Fix] Account is already active! Try logging in directly.');
      } else {
        console.log('\n[Fix] Use these to activate:');
        console.log('  Email: aman@gmail.com');
        console.log('  OTP:', existing.inviteOtp);
        console.log('  Token:', existing.inviteToken);
      }
      await mongoose.disconnect();
      return;
    }

    // Aman not in DB - add him now with the EXACT token/OTP from app
    console.log('[Fix] Aman not found in DB. Creating now...');

    // Find a consultant to assign (Muskan by default)
    const consultant = await User.findOne({ role: 'CONSULTANT', isActive: true });
    if (!consultant) {
      console.log('[Fix] ERROR: No consultant found in DB. Run seed first!');
      await mongoose.disconnect();
      return;
    }

    const aman = await User.create({
      fullName: 'Aman Gujjar',
      email: 'aman@gmail.com',
      phone: '',
      role: 'CLIENT',
      isActive: false,
      inviteToken: 'VA-1438',   // Exact token shown in app
      inviteOtp: '411182',      // Exact OTP shown in app
    });

    // Count existing applications for case code
    const appCount = await VisaApplication.countDocuments();
    const caseCode = `VA-EU-2026-${101 + appCount}`;

    // Create his visa application
    const app = await VisaApplication.create({
      caseCode,
      clientId: aman._id,
      clientName: aman.fullName,
      clientEmail: aman.email,
      category: 'Study Visa',
      destinationCountry: 'Germany',
      currentStageKey: 'FILE_CHECKING',
      assignedConsultantIds: [consultant._id],
    });

    console.log('\n✅ SUCCESS! Aman Gujjar added to MongoDB:');
    console.log('  ID:', aman._id);
    console.log('  Email: aman@gmail.com');
    console.log('  Token: VA-1438');
    console.log('  OTP: 411182');
    console.log('  Case:', caseCode);
    console.log('  Assigned to:', consultant.fullName);
    console.log('\nNow activate in Flutter app:');
    console.log('  Email: aman@gmail.com');
    console.log('  OTP: 411182');
    console.log('  Set any password (min 6 chars)');

    await mongoose.disconnect();
    process.exit(0);
  } catch (error) {
    console.error('[Fix Error]:', error.message);
    process.exit(1);
  }
};

addAman();
