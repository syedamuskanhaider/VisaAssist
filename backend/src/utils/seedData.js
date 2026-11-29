require('dotenv').config();
const mongoose = require('mongoose');
const connectDB = require('../config/db');
const {
  User,
  VisaApplication,
  VisaDocument,
  AiVerificationReport,
  ConversationMessage,
  Appointment,
  Notification,
  ApostilleMonitorLog,
  ChatbotHandoff,
} = require('../models');

const seedData = async () => {
  try {
    await connectDB();
    console.log('[Seed] Clearing existing database collections...');

    await Promise.all([
      User.deleteMany({}),
      VisaApplication.deleteMany({}),
      VisaDocument.deleteMany({}),
      AiVerificationReport.deleteMany({}),
      ConversationMessage.deleteMany({}),
      Appointment.deleteMany({}),
      Notification.deleteMany({}),
      ApostilleMonitorLog.deleteMany({}),
      ChatbotHandoff.deleteMany({}),
    ]);

    console.log('[Seed] Seeding Consultants (FYP Team)...');
    // Note: User pre-save hook will hash password automatically!
    const muskan = new User({
      fullName: 'Syeda Muskan Haider',
      email: 'muskan@visaassist.pk',
      password: 'password123',
      role: 'CONSULTANT',
      phone: '+92 300 4120091',
      specialization: 'EU Study & Apostille Lead',
      isActive: true,
    });
    await muskan.save();

    const ammara = new User({
      fullName: 'Ammara Asghar',
      email: 'ammara@visaassist.pk',
      password: 'password123',
      role: 'CONSULTANT',
      phone: '+92 321 8840122',
      specialization: 'Work & Family Reunion Specialist',
      isActive: true,
    });
    await ammara.save();

    const laiba = new User({
      fullName: 'Laiba Azam',
      email: 'laiba@visaassist.pk',
      password: 'password123',
      role: 'CONSULTANT',
      phone: '+92 333 9912044',
      specialization: 'MOFA, Notary & Embassy Prep',
      isActive: true,
    });
    await laiba.save();

    console.log('[Seed] Seeding Clients (Hamza Tariq & Ayesha Siddiqui)...');
    const hamza = new User({
      fullName: 'Hamza Tariq',
      email: 'hamza.tariq@gmail.com',
      password: 'password123',
      role: 'CLIENT',
      phone: '+92 312 7788991',
      cnicNumber: '34201-5519823-1',
      passportNumber: 'PK7721940',
      isActive: true,
    });
    await hamza.save();

    // Ayesha: Unactivated client with inviteToken and inviteOtp
    const ayesha = new User({
      fullName: 'Ayesha Siddiqui',
      email: 'ayesha.siddiqui@gmail.com',
      role: 'CLIENT',
      phone: '+92 345 1122334',
      cnicNumber: '35202-8831029-4',
      passportNumber: 'PK9081123',
      isActive: false,
      inviteToken: 'VA-2099',
      inviteOtp: '482910',
    });
    await ayesha.save();

    console.log('[Seed] Seeding Visa Application for Hamza Tariq...');
    const now = new Date();
    const hamzaApp = await VisaApplication.create({
      caseCode: 'VA-EU-2026-101',
      clientId: hamza._id,
      clientName: hamza.fullName,
      clientEmail: hamza.email,
      category: 'Study Visa',
      destinationCountry: 'Germany',
      currentStageKey: 'APOSTILLE_ATTESTATION',
      assignedConsultantIds: [muskan._id, laiba._id],
      stages: [
        {
          stageKey: 'FILE_CHECKING',
          title: 'File Checking',
          urduTitle: 'فائل چیکنگ',
          status: 'COMPLETED',
          notes: 'All 5 core files reviewed; Birth Certificate spelling corrected.',
          updatedAt: new Date(now.getTime() - 5 * 24 * 3600 * 1000),
          updatedBy: 'Syeda Muskan Haider',
        },
        {
          stageKey: 'NOTARY_PUBLIC_STAMP',
          title: 'Notary Public Stamp',
          urduTitle: 'نوٹری پبلک اسٹیمپ',
          status: 'COMPLETED',
          notes: 'Affidavit & educational records notarized by Advocate High Court.',
          updatedAt: new Date(now.getTime() - 4 * 24 * 3600 * 1000),
          updatedBy: 'Laiba Azam',
        },
        {
          stageKey: 'MOFA_GENERAL_ATTESTATION',
          title: 'MOFA General Attestation',
          urduTitle: 'وزارت خارجہ تصدیق',
          status: 'COMPLETED',
          notes: 'MOFA counter verification receipt #MOFA-ISB-99812 verified.',
          updatedAt: new Date(now.getTime() - 3 * 24 * 3600 * 1000),
          updatedBy: 'Laiba Azam',
        },
        {
          stageKey: 'APOSTILLE_ATTESTATION',
          title: 'Apostille Attestation',
          urduTitle: 'اپوسٹائل تصدیق',
          status: 'IN_PROGRESS',
          notes: 'AI Monitor checking MOFA Apostille slots every 15 minutes.',
          updatedAt: new Date(now.getTime() - 2 * 3600 * 1000),
          updatedBy: 'Syeda Muskan Haider',
        },
        {
          stageKey: 'TRANSLATION',
          title: 'Translation',
          urduTitle: 'ترجمہ (ٹرانسلیشن)',
          status: 'PENDING',
          notes: 'German certified translation queued after Apostille.',
          updatedAt: new Date(now.getTime() - 5 * 24 * 3600 * 1000),
          updatedBy: 'Syeda Muskan Haider',
        },
        {
          stageKey: 'FILE_PREPARATION',
          title: 'File Preparation',
          urduTitle: 'فائل تیاری',
          status: 'PENDING',
          notes: 'Block account proof & SOP draft awaiting translation finalization.',
          updatedAt: new Date(now.getTime() - 5 * 24 * 3600 * 1000),
          updatedBy: 'Syeda Muskan Haider',
        },
        {
          stageKey: 'COMPLETION',
          title: 'Completion',
          urduTitle: 'تکمیل (فائنل جمع)',
          status: 'PENDING',
          notes: 'Final checklist before German Embassy Islamabad interview.',
          updatedAt: new Date(now.getTime() - 5 * 24 * 3600 * 1000),
          updatedBy: 'Syeda Muskan Haider',
        },
      ],
    });

    console.log('[Seed] Seeding Application for Ayesha Siddiqui...');
    await VisaApplication.create({
      caseCode: 'VA-EU-2026-102',
      clientId: ayesha._id,
      clientName: ayesha.fullName,
      clientEmail: ayesha.email,
      category: 'Family Reunion',
      destinationCountry: 'Italy',
      currentStageKey: 'FILE_CHECKING',
      assignedConsultantIds: [ammara._id],
    });

    console.log('[Seed] Seeding Documents for Hamza...');
    await VisaDocument.create([
      {
        applicationId: hamzaApp._id,
        docType: 'BIRTH_CERTIFICATE',
        title: 'Birth Certificate',
        urduTitle: 'پیدائش کا سرٹیفکیٹ (برتھ سرٹیفکیٹ)',
        isRequired: true,
        status: 'APPROVED',
        currentVersion: 2,
        uploadedBy: hamza._id,
        versions: [
          {
            versionNumber: 1,
            fileName: 'hamza_birth_cert_nadra_v1.pdf',
            fileSizeLabel: '1.4 MB',
            uploadedAt: new Date(now.getTime() - 6 * 24 * 3600 * 1000),
            uploadedBy: 'Hamza Tariq',
          },
          {
            versionNumber: 2,
            fileName: 'hamza_birth_cert_nadra_v2_corrected.pdf',
            fileSizeLabel: '1.6 MB',
            uploadedAt: new Date(now.getTime() - 4 * 24 * 3600 * 1000),
            uploadedBy: 'Hamza Tariq',
          },
        ],
        extractedFields: {
          docType: 'BIRTH_CERTIFICATE',
          docLabel: 'Union Council / NADRA Birth Certificate',
          fullName: 'Hamza Tariq',
          fatherOrSpouseName: 'Tariq Mahmood',
          dateOfBirth: '1999-05-14',
          identityNumber: '34201-5519823-1',
          issueOrExpiryDate: '2024-03-12',
        },
      },
      {
        applicationId: hamzaApp._id,
        docType: 'PASSPORT',
        title: 'Valid Passport (All Pages)',
        urduTitle: 'پاسپورٹ (تمام صفحات)',
        isRequired: true,
        status: 'APPROVED',
        currentVersion: 1,
        uploadedBy: hamza._id,
        versions: [
          {
            versionNumber: 1,
            fileName: 'passport_scan_hamza.pdf',
            fileSizeLabel: '4.8 MB',
            uploadedAt: new Date(now.getTime() - 6 * 24 * 3600 * 1000),
            uploadedBy: 'Hamza Tariq',
          },
        ],
        extractedFields: {
          docType: 'PASSPORT',
          docLabel: 'Islamic Republic of Pakistan Passport',
          fullName: 'Hamza Tariq',
          fatherOrSpouseName: 'Tariq Mahmood',
          dateOfBirth: '1999-05-14',
          identityNumber: 'PK7721940',
          issueOrExpiryDate: '2031-08-20',
        },
      },
    ]);

    console.log('[Seed] Seeding Chat Messages between Muskan and Hamza...');
    await ConversationMessage.create([
      {
        applicationId: hamzaApp._id,
        senderId: muskan._id,
        senderName: 'Syeda Muskan Haider',
        senderRole: 'Consultant',
        type: 'TEXT',
        text: 'Welcome Hamza! Please upload your Birth Certificate, Nikkah Nama, FRC, CNIC and Passport so our AI + consultant team can verify consistency.',
        language: 'EN',
        isRead: true,
        sentAt: new Date(now.getTime() - 6 * 24 * 3600 * 1000),
      },
      {
        applicationId: hamzaApp._id,
        senderId: hamza._id,
        senderName: 'Hamza Tariq',
        senderRole: 'Client',
        type: 'TEXT',
        text: 'جی میڈم، میں نے تمام دستاویزات اپ لوڈ کر دی ہیں۔ براہ کرم چیک کر لیں۔',
        language: 'UR',
        isRead: true,
        sentAt: new Date(now.getTime() - 5 * 24 * 3600 * 1000),
      },
    ]);

    console.log('[Seed] Seeding Notifications...');
    await Notification.create([
      {
        recipientUserId: hamza._id,
        recipientRole: 'CLIENT',
        applicationId: hamzaApp._id,
        type: 'STAGE_ADVANCED',
        title: 'MOFA General Attestation Completed!',
        urduTitle: 'وزارت خارجہ تصدیق مکمل ہو گئی!',
        body: 'Your file has progressed to Stage 4: Apostille Attestation.',
        urduBody: 'آپ کی فائل مرحلہ 4: اپوسٹائل تصدیق پر منتقل ہو گئی ہے۔',
        isRead: false,
      },
      {
        recipientRole: 'CONSULTANT',
        applicationId: hamzaApp._id,
        type: 'APOSTILLE_SLOT_OPEN',
        title: 'MOFA Apostille Slot Alert (AI Monitor)',
        urduTitle: 'اپوسٹائل سلاٹ الرٹ (اے آئی مانیٹر)',
        body: '3 slots opened at Islamabad MOFA liaison center for Dec 4.',
        urduBody: 'اسلام آباد آفس کے لیے 3 اپوسٹائل سلاٹس کھل گئی ہیں۔',
        isRead: false,
      },
    ]);

    console.log('[Seed] Database successfully seeded with Muskan & Hamza data!');
    process.exit(0);
  } catch (error) {
    console.error('[Seed Error]:', error);
    process.exit(1);
  }
};

seedData();
