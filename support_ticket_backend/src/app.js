
const express = require('express');
const cors = require('cors');

const authRoutes = require('./routes/authRoutes');
const userRoutes = require('./routes/userRoutes');

const app = express();

app.use(cors());
app.use(express.json());

app.get('/', (req, res) => {
  res.status(200).json({
    success: true,
    message: 'Support Ticket Backend is running!',
  });
});

app.use('/api/auth', authRoutes);
app.use('/api/auth', userRoutes);

module.exports = app;
