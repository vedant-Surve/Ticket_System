
const { auth } = require('../config/firebase');

const verifyToken = async (req, res, next) => {
  try {
    // Read Authorization header
    const authHeader = req.headers.authorization;

    // Check whether token exists
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({
        success: false,
        message: 'Unauthorized: Token not provided',
      });
    }

    // Extract Firebase ID token
    const idToken = authHeader.split(' ')[1];

    // Verify token using Firebase Admin SDK
    const decodedToken = await auth.verifyIdToken(idToken);

    // Attach authenticated user information to request
    req.user = {
      uid: decodedToken.uid,
      email: decodedToken.email,
    };

    next();

  } catch (error) {
    console.error('Token verification failed:', error.message);

    return res.status(401).json({
      success: false,
      message: 'Unauthorized: Invalid or expired token',
    });
  }
};

module.exports = verifyToken;
