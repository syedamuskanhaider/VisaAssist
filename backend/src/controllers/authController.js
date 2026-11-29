const { User, VisaApplication } = require('../models');

/**
 * @desc   Register a new Consultant
 * @route  POST /api/auth/register-consultant
 * @access Public
 */
const registerConsultant = async (req, res) => {
  try {
    const { fullName, email, password, phone, specialization } = req.body;

    if (!fullName || !email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Full name, email, and password are required.',
      });
    }

    if (password.length < 6) {
      return res.status(400).json({
        success: false,
        message: 'Password must be at least 6 characters long.',
      });
    }

    const normalizedEmail = email.trim().toLowerCase();
    const existingUser = await User.findOne({ email: normalizedEmail });

    if (existingUser) {
      return res.status(400).json({
        success: false,
        message: `An account with email "${normalizedEmail}" already exists.`,
      });
    }

    const consultant = new User({
      fullName: fullName.trim(),
      email: normalizedEmail,
      password,
      role: 'CONSULTANT',
      phone: phone || '',
      specialization: specialization || 'General EU Visa Consultant',
      isActive: true,
    });

    await consultant.save();
    const token = consultant.generateToken();

    res.status(201).json({
      success: true,
      message: 'Consultant account registered successfully.',
      token,
      user: {
        id: consultant._id,
        fullName: consultant.fullName,
        email: consultant.email,
        role: consultant.role,
        phone: consultant.phone,
        specialization: consultant.specialization,
        preferredLang: consultant.preferredLang,
        isActive: consultant.isActive,
      },
    });
  } catch (error) {
    console.error('Consultant registration error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error during consultant registration.',
      error: error.message,
    });
  }
};

/**
 * @desc   Login user (Consultant or Client)
 * @route  POST /api/auth/login
 * @access Public
 */
const login = async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Please provide both email and password.',
      });
    }

    const normalizedEmail = email.trim().toLowerCase();
    const user = await User.findOne({ email: normalizedEmail });

    if (!user) {
      return res.status(401).json({
        success: false,
        message: 'Invalid email or password.',
      });
    }

    // Check account activation
    if (!user.isActive) {
      return res.status(403).json({
        success: false,
        isInactive: true,
        message:
          'Your account is not activated yet. Please activate your account using the activation link or OTP sent by your consultant.',
      });
    }

    // Check password
    const isMatch = await user.matchPassword(password);
    if (!isMatch) {
      return res.status(401).json({
        success: false,
        message: 'Invalid email or password.',
      });
    }

    // Generate JWT token
    const token = user.generateToken();

    // Fetch user application if client
    let application = null;
    if (user.role === 'CLIENT') {
      application = await VisaApplication.findOne({ clientId: user._id });
    }

    res.status(200).json({
      success: true,
      message: 'Login successful.',
      token,
      user: {
        id: user._id,
        fullName: user.fullName,
        email: user.email,
        role: user.role,
        phone: user.phone,
        cnicNumber: user.cnicNumber,
        passportNumber: user.passportNumber,
        specialization: user.specialization,
        preferredLang: user.preferredLang,
        isActive: user.isActive,
      },
      application,
    });
  } catch (error) {
    console.error('Login error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error during login.',
      error: error.message,
    });
  }
};

/**
 * @desc   Client account activation via Token or OTP
 * @route  POST /api/auth/activate
 * @access Public
 */
const activateAccount = async (req, res) => {
  try {
    const { email, inviteToken, inviteOtp, password } = req.body;

    const trimmedEmail = email ? email.trim().toLowerCase() : '';
    const trimmedToken = inviteToken ? inviteToken.trim() : '';
    const trimmedOtp = inviteOtp ? inviteOtp.trim() : '';

    if ((!trimmedEmail && !trimmedToken) || (!trimmedToken && !trimmedOtp) || !password) {
      return res.status(400).json({
        success: false,
        message:
          'Please provide client email or invite token, verification OTP, and password.',
      });
    }

    if (password.length < 6) {
      return res.status(400).json({
        success: false,
        message: 'Password must be at least 6 characters long.',
      });
    }

    const searchConditions = [];
    if (trimmedEmail) searchConditions.push({ email: trimmedEmail });
    if (trimmedToken) searchConditions.push({ inviteToken: trimmedToken });

    const user = await User.findOne({ $or: searchConditions });

    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'Client profile not found. Please verify email or invitation token.',
      });
    }

    if (user.isActive) {
      return res.status(400).json({
        success: false,
        message: 'This account is already activated. Please log in directly.',
      });
    }

    // Validate token or OTP
    const isTokenMatch =
      trimmedToken &&
      user.inviteToken &&
      user.inviteToken.toUpperCase() === trimmedToken.toUpperCase();
    const isOtpMatch =
      trimmedOtp && user.inviteOtp && user.inviteOtp === trimmedOtp;

    if (!isTokenMatch && !isOtpMatch) {
      return res.status(400).json({
        success: false,
        message: 'Invalid activation link token or OTP code.',
      });
    }

    // Update password, mark active, clear invitation tokens
    user.password = password;
    user.isActive = true;
    user.inviteToken = null;
    user.inviteOtp = null;
    await user.save();

    const token = user.generateToken();
    const application = await VisaApplication.findOne({ clientId: user._id });

    res.status(200).json({
      success: true,
      message: 'Account activated successfully! You are now logged in.',
      token,
      user: {
        id: user._id,
        fullName: user.fullName,
        email: user.email,
        role: user.role,
        phone: user.phone,
        cnicNumber: user.cnicNumber,
        passportNumber: user.passportNumber,
        preferredLang: user.preferredLang,
        isActive: user.isActive,
      },
      application,
    });
  } catch (error) {
    console.error('Activation error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error during activation.',
      error: error.message,
    });
  }
};

/**
 * @desc   Get current logged in user details
 * @route  GET /api/auth/me
 * @access Protected
 */
const getMe = async (req, res) => {
  try {
    const user = req.user;
    let application = null;
    if (user.role === 'CLIENT') {
      application = await VisaApplication.findOne({ clientId: user._id });
    }

    res.status(200).json({
      success: true,
      user: {
        id: user._id,
        fullName: user.fullName,
        email: user.email,
        role: user.role,
        phone: user.phone,
        cnicNumber: user.cnicNumber,
        passportNumber: user.passportNumber,
        specialization: user.specialization,
        preferredLang: user.preferredLang,
        isActive: user.isActive,
      },
      application,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Server error retrieving user profile.',
      error: error.message,
    });
  }
};

/**
 * @desc   Logout user
 * @route  POST /api/auth/logout
 * @access Public / Protected
 */
const logout = async (req, res) => {
  res.status(200).json({
    success: true,
    message: 'User logged out successfully.',
  });
};

module.exports = {
  registerConsultant,
  login,
  activateAccount,
  getMe,
  logout,
};
