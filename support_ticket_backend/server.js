
require('dotenv').config();

const app = require('./src/app');
require('./src/config/firebase');

const PORT = process.env.PORT || 5000;

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Server running on port ${PORT}`);
  console.log('Listening on all network interfaces');
});
