const express = require('express');
const router = express.Router();
const {
  registerConsultant,
  login,
  activateAccount,
  getMe,
  logout,
} = require('../controllers/authController');
const { protect } = require('../middleware/authMiddleware');

router.post('/register-consultant', registerConsultant);
router.post('/login', login);
router.post('/activate', activateAccount);
router.post('/logout', logout);
router.get('/me', protect, getMe);

module.exports = router;
