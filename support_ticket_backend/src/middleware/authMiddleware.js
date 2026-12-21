
const { auth } = require('../config/firebase');

const verifyToken = async (req, res, next) => {
  try {
    // Read Authorization header
    const authHeader = req.headers.authorization;

    // Debug information
    console.log('\n========== AUTH MIDDLEWARE ==========');
    console.log('Request URL:', req.originalUrl);
    console.log('Request Method:', req.method);
    console.log('Authorization header present:', !!authHeader);
    console.log(
      'Bearer prefix present:',
      !!authHeader?.startsWith('Bearer ')
    );

    // Check whether token exists
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      console.log('Authentication failed: Token not provided');

      return res.status(401).json({
        success: false,
        message: 'Unauthorized: Token not provided',
      });
    }

    // Extract Firebase ID token
    const idToken = authHeader.slice(7);

    if (!idToken) {
      console.log('Authentication failed: Empty token');

      return res.status(401).json({
        success: false,
        message: 'Unauthorized: Token not provided',
      });
    }

    // Verify token using Firebase Admin SDK
    const decodedToken = await auth.verifyIdToken(idToken);

    // Attach authenticated user information to request
    req.user = {
      uid: decodedToken.uid,
      email: decodedToken.email,
    };

    console.log('Token verified successfully');
    console.log('Authenticated UID:', req.user.uid);
    console.log('Authenticated Email:', req.user.email);
    console.log('====================================\n');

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
