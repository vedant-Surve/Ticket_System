
const express = require('express');
const router = express.Router();

const verifyToken = require('../middleware/authMiddleware');
const allowRoles = require('../middleware/roleMiddleware');

const {
  upload,
  validateImages,
} = require('../middleware/uploadMiddleware');

const ticketController = require('../controllers/ticketController');

// Debug: Verify imported handlers
console.log('Ticket route handler types:', {
  verifyToken: typeof verifyToken,
  allowRoles: typeof allowRoles,
  upload: typeof upload,
  validateImages: typeof validateImages,
  createTicket: typeof ticketController.createTicket,
  getMyTickets: typeof ticketController.getMyTickets,
  addComment: typeof ticketController.addComment,
  getComments: typeof ticketController.getComments,
  getAssignedTickets: typeof ticketController.getAssignedTickets,
  updateTicketStatus: typeof ticketController.updateTicketStatus,
});

// Get tickets created by the logged-in user
router.get(
  '/my-tickets',
  verifyToken,
  ticketController.getMyTickets
);

// Create a ticket with optional image attachments (maximum 5)
router.post(
  '/',
  verifyToken,
  upload.array('images', 5),
  validateImages,
  ticketController.createTicket
);

// Add a comment
router.post(
  '/:id/comments',
  verifyToken,
  ticketController.addComment
);

// Get ticket comments
router.get(
  '/:id/comments',
  verifyToken,
  ticketController.getComments
);

// Get tickets assigned to the support agent
router.get(
  '/assigned',
  verifyToken,
  allowRoles('support_agent'),
  ticketController.getAssignedTickets
);

// Update ticket status
router.patch(
  '/:id/status',
  verifyToken,
  ticketController.updateTicketStatus
);

module.exports = router;
