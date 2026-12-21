
const express = require('express');
const router = express.Router();

const verifyToken = require('../middleware/authMiddleware');
const allowRoles = require('../middleware/roleMiddleware');

const {
  createSupportAgent,
  deleteSupportAgent,
  getSupportAgents,
  getDashboardAnalytics,
  getAllUsers,
  activateSupportAgent,
  getEndUserDetails,
} = require('../controllers/adminController');

// Create a support agent
router.post(
  '/agents',
  verifyToken,
  allowRoles('admin'),
  createSupportAgent
);

// Get all support agents
router.get(
  '/agents',
  verifyToken,
  allowRoles('admin'),
  getSupportAgents
);

// Deactivate a support agent
router.delete(
  '/agents/:agentId',
  verifyToken,
  allowRoles('admin'),
  deleteSupportAgent
);

// Get Admin Dashboard Analytics
router.get(
  '/dashboard',
  verifyToken,
  allowRoles('admin'),
  getDashboardAnalytics
);

// Get all registered End Users
router.get(
  '/users',
  verifyToken,
  allowRoles('admin'),
  getAllUsers
);

// Get individual End User details, ticket history and statistics
router.get(
  '/users/:userId',
  verifyToken,
  allowRoles('admin'),
  getEndUserDetails
);

// Activate a support agent
router.patch(
  '/agents/:agentId/activate',
  verifyToken,
  allowRoles('admin'),
  activateSupportAgent
);

module.exports = router;
