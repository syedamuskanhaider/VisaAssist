const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

const userSchema = new mongoose.Schema(
  {
    fullName: {
      type: String,
      required: [true, 'Full name is required'],
      trim: true,
    },
    email: {
      type: String,
      required: [true, 'Email is required'],
      unique: true,
      lowercase: true,
      trim: true,
    },
    password: {
      type: String,
      minlength: 6,
    },
    role: {
      type: String,
      enum: ['CONSULTANT', 'CLIENT'],
      default: 'CLIENT',
    },
    phone: {
      type: String,
      default: '',
    },
    cnicNumber: {
      type: String,
      default: '',
    },
    passportNumber: {
      type: String,
      default: '',
    },
    preferredLang: {
      type: String,
      enum: ['EN', 'UR'],
      default: 'EN',
    },
    specialization: {
      type: String,
      default: '',
    },
    isActive: {
      type: Boolean,
      default: false,
    },
    inviteToken: {
      type: String,
      default: null,
    },
    inviteOtp: {
      type: String,
      default: null,
    },
    avatarUrl: {
      type: String,
      default: '',
    },
  },
  {
    timestamps: true,
    toJSON: {
      transform: function (doc, ret) {
        delete ret.password;
        return ret;
      },
    },
  }
);

// Hash password before saving if modified
userSchema.pre('save', async function () {
  if (!this.isModified('password') || !this.password) {
    return;
  }
  const salt = await bcrypt.genSalt(10);
  this.password = await bcrypt.hash(this.password, salt);
});

// Compare password
userSchema.methods.matchPassword = async function (enteredPassword) {
  if (!this.password) return false;
  return await bcrypt.compare(enteredPassword, this.password);
};

// Generate JWT token
userSchema.methods.generateToken = function () {
  return jwt.sign(
    {
      id: this._id,
      email: this.email,
      role: this.role,
      fullName: this.fullName,
    },
    process.env.JWT_SECRET || 'visa_assist_super_secret_jwt_key_fyp_2026',
    { expiresIn: '30d' }
  );
};

const User = mongoose.model('User', userSchema);
module.exports = User;
