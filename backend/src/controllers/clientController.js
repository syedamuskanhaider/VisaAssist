const mongoose = require('mongoose');
const {
  User,
  VisaApplication,
  VisaDocument,
  Notification,
} = require('../models');
const { sendClientInvitationEmail } = require('../utils/emailService');

// Standard document checklist templates for new visa files
const standardDocuments = [
  {
    docType: 'BIRTH_CERTIFICATE',
    title: 'Birth Certificate',
    urduTitle: 'پیدائش کا سرٹیفکیٹ (برتھ سرٹیفکیٹ)',
    isRequired: true,
  },
  {
    docType: 'NIKKAH_NAMA',
    title: 'Nikkah Nama',
    urduTitle: 'نکاح نامہ / میرج رجسٹریشن سرٹیفکیٹ',
    isRequired: false,
  },
  {
    docType: 'FRC',
    title: 'FRC (Family Registration Certificate)',
    urduTitle: 'فیملی رجسٹریشن سرٹیفکیٹ (نادرا)',
    isRequired: true,
  },
  {
    docType: 'ID_CARD',
    title: 'National ID Card (CNIC / Smart Card)',
    urduTitle: 'شناختی کارڈ (سی این آئی سی)',
    isRequired: true,
  },
  {
    docType: 'PASSPORT',
    title: 'Valid Passport (All Pages)',
    urduTitle: 'پاسپورٹ (تمام صفحات)',
    isRequired: true,
  },
];

/**
 * @desc   Add a new client and initialize visa application & activation invitation
 * @route  POST /api/clients
 * @access Protected (CONSULTANT only)
 */
const addClient = async (req, res) => {
  try {
    const {
      fullName,
      email,
      phone,
      cnicNumber,
      passportNumber,
      visaCategory = 'Study Visa',
      destinationCountry = 'Germany',
      assignedConsultantIds,
    } = req.body;

    if (!fullName || !email) {
      return res.status(400).json({
        success: false,
        message: 'Client full name and email are required.',
      });
    }

    const normalizedEmail = email.trim().toLowerCase();

    // Determine assigned consultants (defaults to creator consultant if empty)
    let assignedList = [req.user._id];
    if (Array.isArray(assignedConsultantIds) && assignedConsultantIds.length > 0) {
      const validIds = assignedConsultantIds.filter((id) =>
        mongoose.Types.ObjectId.isValid(id)
      );
      if (validIds.length > 0) {
        assignedList = validIds;
      }
      if (!assignedList.some((id) => id.toString() === req.user._id.toString())) {
        assignedList.push(req.user._id);
      }
    }

    // Check if user already exists
    const existingUser = await User.findOne({ email: normalizedEmail });
    let client = existingUser;

    if (existingUser) {
      // If user exists (either active or inactive), refresh activation credentials and update details
      client.fullName = fullName.trim();
      client.phone = phone || client.phone || '';
      client.cnicNumber = cnicNumber || client.cnicNumber || '';
      client.passportNumber = passportNumber || client.passportNumber || '';
      client.inviteToken = `VA-${Math.floor(1000 + Math.random() * 9000)}`;
      client.inviteOtp = String(Math.floor(100000 + Math.random() * 900000));
      client.isActive = false; // Reset to pending activation so client can re-activate with fresh OTP
      await client.save();
    } else {
      // Generate 4-digit unique token code and 6-digit OTP
      const inviteToken = `VA-${Math.floor(1000 + Math.random() * 9000)}`;
      const inviteOtp = String(Math.floor(100000 + Math.random() * 900000));

      client = await User.create({
        fullName: fullName.trim(),
        email: normalizedEmail,
        phone: phone || '',
        cnicNumber: cnicNumber || '',
        passportNumber: passportNumber || '',
        role: 'CLIENT',
        isActive: false,
        inviteToken,
        inviteOtp,
      });
    }

    // 2. Find or create Visa Application with guaranteed unique case code
    let application = await VisaApplication.findOne({ clientId: client._id });
    if (!application) {
      let nextNum = 101;
      const lastApp = await VisaApplication.findOne().sort({ createdAt: -1 });
      if (lastApp && lastApp.caseCode) {
        const match = lastApp.caseCode.match(/-(\d+)$/);
        if (match) {
          nextNum = parseInt(match[1], 10) + 1;
        }
      }
      let caseCode = `VA-EU-2026-${nextNum}`;
      while (await VisaApplication.exists({ caseCode })) {
        nextNum++;
        caseCode = `VA-EU-2026-${nextNum}`;
      }

      application = await VisaApplication.create({
        caseCode,
        clientId: client._id,
        clientName: client.fullName,
        clientEmail: client.email,
        category: visaCategory,
        destinationCountry,
        currentStageKey: 'FILE_CHECKING',
        assignedConsultantIds: assignedList,
      });
    } else {
      application.clientName = client.fullName;
      application.clientEmail = client.email;
      application.category = visaCategory;
      application.destinationCountry = destinationCountry;
      application.assignedConsultantIds = assignedList;
      await application.save();
    }

    // 3. Initialize Standard Document Checklist if not already created
    for (const doc of standardDocuments) {
      const exists = await VisaDocument.exists({
        applicationId: application._id,
        docType: doc.docType,
      });
      if (!exists) {
        await VisaDocument.create({
          applicationId: application._id,
          docType: doc.docType,
          title: doc.title,
          urduTitle: doc.urduTitle,
          isRequired: doc.isRequired,
          status: 'UPLOADED',
          currentVersion: 1,
          versions: [],
        });
      }
    }

    // 4. Create notification for Consultant (safe, non-fatal)
    try {
      await Notification.create({
        recipientRole: 'CONSULTANT',
        applicationId: application._id,
        type: 'CLIENT_INVITED',
        title: `Client Enrolled: ${client.fullName}`,
        urduTitle: `کلائنٹ شامل کیا گیا: ${client.fullName}`,
        body: `Case ${application.caseCode} for ${destinationCountry} (${visaCategory}). Activation OTP ready.`,
        urduBody: `کیس ${application.caseCode} برائے ${destinationCountry}۔ ایکٹیویشن کوڈ جاری کر دیا گیا۔`,
      });
    } catch (notifErr) {
      console.warn('[Notification Warning]:', notifErr.message);
    }

    const activationBaseUrl =
      process.env.APP_ACTIVATION_URL || 'https://visaassist.app/activate';
    const activationLink = `${activationBaseUrl}?token=${client.inviteToken}&email=${encodeURIComponent(
      client.email
    )}`;

    // 5. Dispatch activation invitation email via SMTP
    let emailResult = { success: false, simulated: true };
    try {
      emailResult = await sendClientInvitationEmail({
        toEmail: client.email,
        clientName: client.fullName,
        caseCode: application.caseCode,
        destinationCountry: application.destinationCountry,
        visaCategory: application.category,
        inviteOtp: client.inviteOtp,
        inviteToken: client.inviteToken,
        activationLink,
      });
    } catch (emailErr) {
      console.error('[Email Dispatch Error]:', emailErr.message);
    }

    // Console log for easy reference during FYP presentation and development
    console.log('\n╔══════════════════════════════════════════════════════╗');
    console.log('║           CLIENT ACTIVATION DETAILS                 ║');
    console.log('╠══════════════════════════════════════════════════════╣');
    console.log(`║  Client   : ${client.fullName.padEnd(38)}║`);
    console.log(`║  Email    : ${client.email.padEnd(38)}║`);
    console.log(`║  Case Code: ${application.caseCode.padEnd(38)}║`);
    console.log(`║  OTP CODE : ${client.inviteOtp.padEnd(38)}║`);
    console.log(`║  Token    : ${client.inviteToken.padEnd(38)}║`);
    console.log(`║  Email Sent: ${String(emailResult?.success || false).padEnd(37)}║`);
    console.log('╚══════════════════════════════════════════════════════╝\n');

    return res.status(201).json({
      success: true,
      message: 'Client added successfully and activation invitation dispatched.',
      client: {
        id: client._id,
        fullName: client.fullName,
        email: client.email,
        phone: client.phone,
        cnicNumber: client.cnicNumber,
        passportNumber: client.passportNumber,
        role: client.role,
        isActive: client.isActive,
      },
      application: {
        id: application._id,
        caseCode: application.caseCode,
        category: application.category,
        destinationCountry: application.destinationCountry,
        currentStageKey: application.currentStageKey,
      },
      invitation: {
        activationLink,
        inviteToken: client.inviteToken,
        inviteOtp: client.inviteOtp,
        emailDispatched: true,
      },
    });
  } catch (error) {
    console.error('Error adding client:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to create client.',
      error: error.message,
    });
  }
};

/**
 * @desc   Get all clients assigned to the logged-in consultant
 * @route  GET /api/clients
 * @access Protected (CONSULTANT only)
 */
const getClients = async (req, res) => {
  try {
    const consultantId = req.user._id;

    // Filter: Only applications assigned to this consultant
    const applications = await VisaApplication.find({
      assignedConsultantIds: consultantId,
    }).sort({ createdAt: -1 });

    const clientIds = applications.map((app) => app.clientId);

    const clients = await User.find({
      _id: { $in: clientIds },
      role: 'CLIENT',
    }).select('-password');

    const appMap = {};
    applications.forEach((app) => {
      appMap[app.clientId.toString()] = app;
    });

    const enrichedClients = clients.map((c) => ({
      ...c.toObject(),
      application: appMap[c._id.toString()] || null,
    }));

    res.status(200).json({
      success: true,
      count: enrichedClients.length,
      clients: enrichedClients,
    });
  } catch (error) {
    console.error('Error fetching clients:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to retrieve clients.',
      error: error.message,
    });
  }
};

/**
 * @desc   Get all registered consultants for selection dropdown
 * @route  GET /api/clients/consultants
 * @access Protected
 */
const getConsultants = async (req, res) => {
  try {
    const consultants = await User.find({ role: 'CONSULTANT', isActive: true })
      .select('fullName email specialization phone avatarUrl')
      .sort({ fullName: 1 });

    res.status(200).json({
      success: true,
      count: consultants.length,
      consultants,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Failed to retrieve consultants list.',
      error: error.message,
    });
  }
};

/**
 * @desc   Get single client by ID with full details
 * @route  GET /api/clients/:id
 * @access Protected
 */
const getClientById = async (req, res) => {
  try {
    const { id } = req.params;
    const client = await User.findById(id).select('-password');

    if (!client || client.role !== 'CLIENT') {
      return res.status(404).json({
        success: false,
        message: 'Client not found.',
      });
    }

    const application = await VisaApplication.findOne({
      clientId: client._id,
    }).populate('assignedConsultantIds', 'fullName email specialization phone');

    let documents = [];
    if (application) {
      documents = await VisaDocument.find({ applicationId: application._id });
    }

    res.status(200).json({
      success: true,
      client,
      application,
      documents,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Failed to retrieve client details.',
      error: error.message,
    });
  }
};

module.exports = {
  addClient,
  getClients,
  getConsultants,
  getClientById,
};
