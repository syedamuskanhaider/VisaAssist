const express = require('express');
const router = express.Router();
const {
  addClient,
  getClients,
  getConsultants,
  getClientById,
} = require('../controllers/clientController');
const { protect, requireRole } = require('../middleware/authMiddleware');

// All client management routes are protected
router.use(protect);

// Dropdown endpoint: Get all registered consultants
router.get('/consultants', getConsultants);

// Consultants can add and view their assigned clients
router.post('/', requireRole('CONSULTANT'), addClient);
router.get('/', requireRole('CONSULTANT'), getClients);
router.get('/:id', getClientById);

module.exports = router;
