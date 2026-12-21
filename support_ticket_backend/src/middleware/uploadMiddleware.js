
const multer = require('multer');

const storage = multer.memoryStorage();

const allowedTypes = [
  'image/jpeg',
  'image/png',
  'image/webp',
  'application/octet-stream',
];

const fileFilter = (req, file, cb) => {
  console.log('Incoming image:', {
    name: file.originalname,
    mimetype: file.mimetype,
  });

  if (allowedTypes.includes(file.mimetype)) {
    cb(null, true);
  } else {
    cb(new Error(`Unsupported file type: ${file.mimetype}`), false);
  }
};

const upload = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: 5 * 1024 * 1024,
    files: 5,
  },
});

// Validate actual image signatures after Multer reads the files.
const validateImages = (req, res, next) => {
  if (!req.files || req.files.length === 0) {
    return next();
  }

  for (const file of req.files) {
    const buffer = file.buffer;

    const isJPEG =
      buffer.length >= 3 &&
      buffer[0] === 0xff &&
      buffer[1] === 0xd8 &&
      buffer[2] === 0xff;

    const isPNG =
      buffer.length >= 8 &&
      buffer.subarray(0, 8).equals(
        Buffer.from([
          0x89, 0x50, 0x4e, 0x47,
          0x0d, 0x0a, 0x1a, 0x0a,
        ])
      );

    const isWEBP =
      buffer.length >= 12 &&
      buffer.toString('ascii', 0, 4) === 'RIFF' &&
      buffer.toString('ascii', 8, 12) === 'WEBP';

    if (!isJPEG && !isPNG && !isWEBP) {
      return res.status(400).json({
        success: false,
        message: `Invalid image content: ${file.originalname}. Only JPG, PNG and WEBP are supported.`,
      });
    }
  }

  next();
};

module.exports = {
  upload,
  validateImages,
};
