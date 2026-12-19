
const express = require('express');

const router = express.Router();

const verifyToken = require('../middleware/authMiddleware');
const { registerProfile } = require('../controllers/userController');

// Register authenticated user's Firestore profile
router.post('/register-profile', verifyToken, registerProfile);

module.exports = router;
