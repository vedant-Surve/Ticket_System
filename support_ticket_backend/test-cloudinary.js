require('dotenv').config();

const cloudinary = require('./src/config/cloudinary');

async function testCloudinary() {
  try {
    console.log('Testing Cloudinary configuration...');

    console.log({
      cloudName: process.env.CLOUDINARY_CLOUD_NAME,
      apiKeyLoaded: Boolean(process.env.CLOUDINARY_API_KEY),
      apiSecretLoaded: Boolean(process.env.CLOUDINARY_API_SECRET),
    });

    const result = await cloudinary.api.ping();

    console.log('SUCCESS:', result);

  } catch (error) {
    console.error('FULL ERROR:', error);
    console.error('ERROR PROPERTIES:', Object.getOwnPropertyNames(error));

    console.error('Response:', error.response);
    console.error('Stack:', error.stack);
  }
}

testCloudinary();