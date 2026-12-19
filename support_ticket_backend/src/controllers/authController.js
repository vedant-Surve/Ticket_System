
const { db } = require('../config/firebase');

const getCurrentUser = async (req, res) => {
  try {
    // Get authenticated user's UID from Firebase token.
    const uid = req.user.uid;

    // Fetch user profile from Firestore.
    const userRef = db.collection('users').doc(uid);
    const userSnapshot = await userRef.get();

    // Check whether profile exists.
    if (!userSnapshot.exists) {
      return res.status(404).json({
        success: false,
        message: 'User profile not found',
      });
    }

    const userProfile = userSnapshot.data();

    return res.status(200).json({
      success: true,
      message: 'User authenticated successfully',
      user: userProfile,
    });

  } catch (error) {
    console.error('Get current user error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to fetch user profile',
    });
  }
};

module.exports = {
  getCurrentUser,
};
