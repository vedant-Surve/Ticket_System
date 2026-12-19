
const { initializeApp, cert } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');
const { getStorage } = require('firebase-admin/storage');

const serviceAccount = require('../../serviceAccountKey.json');

// Initialize Firebase Admin
const firebaseApp = initializeApp({
  credential: cert(serviceAccount),
});

// Initialize Firebase services
const auth = getAuth(firebaseApp);
const db = getFirestore(firebaseApp);
const storage = getStorage(firebaseApp);

console.log('Firebase Admin SDK initialized successfully');

module.exports = {
  admin: firebaseApp,
  auth,
  db,
  storage,
};
