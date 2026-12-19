
const { db } = require('../config/firebase');

const registerProfile = async (req, res) => {
  try {
    const { name } = req.body;

    if (!name || typeof name !== 'string' || name.trim().length < 2) {
      return res.status(400).json({
        success: false,
        message: 'Name must contain at least 2 characters',
      });
    }

    const uid = req.user.uid;
    const email = req.user.email;

    if (!email) {
      return res.status(400).json({
        success: false,
        message: 'Email not found in Firebase account',
      });
    }

    const userRef = db.collection('users').doc(uid);
    const userSnapshot = await userRef.get();

    if (userSnapshot.exists) {
      return res.status(409).json({
        success: false,
        message: 'User profile already exists',
      });
    }

    const userProfile = {
      uid,
      name: name.trim(),
      email,
      role: 'end_user',
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    await userRef.create(userProfile);

    return res.status(201).json({
      success: true,
      message: 'User profile created successfully',
      user: userProfile,
    });
  } catch (error) {
    console.error('Profile registration error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to create user profile',
    });
  }
};

module.exports = {
  registerProfile,
};
