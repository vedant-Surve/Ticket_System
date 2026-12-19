
const express = require('express');

const router = express.Router();

const verifyToken = require('../middleware/authMiddleware');
const { getCurrentUser } = require('../controllers/authController');

// Protected route
router.get('/me', verifyToken, getCurrentUser);

module.exports = router;
