
const { db } = require('../config/firebase');

const allowRoles = (...allowedRoles) => {
  return async (req, res, next) => {
    try {
      const uid = req.user.uid;

      const userSnapshot = await db
        .collection('users')
        .doc(uid)
        .get();

      if (!userSnapshot.exists) {
        return res.status(404).json({
          success: false,
          message: 'User profile not found',
        });
      }

      const user = userSnapshot.data();

      if (!allowedRoles.includes(user.role)) {
        return res.status(403).json({
          success: false,
          message: 'Access denied: Insufficient permissions',
        });
      }

      req.user.role = user.role;
      req.user.name = user.name;

      next();
    } catch (error) {
      console.error('Role verification error:', error);

      return res.status(500).json({
        success: false,
        message: 'Failed to verify user role',
      });
    }
  };
};

module.exports = allowRoles;
