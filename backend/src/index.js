const path = require('path');
require('dotenv').config({ path: path.resolve(__dirname, '../.env') });
const express = require('express');
const http = require('http');
const cors = require('cors');
const { Server } = require('socket.io');

const connectDB = require('./config/db');
const authRoutes = require('./routes/authRoutes');
const clientRoutes = require('./routes/clientRoutes');

// Connect to MongoDB
connectDB();

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: { origin: '*', methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE'] },
});

// Middleware
app.use(cors());
app.use(express.json());

// Attach io to request object for real-time alerts inside controllers
app.use((req, res, next) => {
  req.io = io;
  next();
});

// Routes
app.use('/api/auth', authRoutes);
app.use('/api/clients', clientRoutes);

// Health check for Flutter & Postman
app.get('/api/health', (req, res) => {
  res.json({
    service: 'visa-assist-backend',
    status: 'ok',
    database: 'MongoDB',
    timestamp: new Date().toISOString(),
  });
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: `API Route not found: ${req.method} ${req.originalUrl}`,
  });
});

// Global error handler
app.use((err, req, res, next) => {
  console.error('[Unhandled Error]:', err.stack);
  res.status(500).json({
    success: false,
    message: 'Internal server error',
    error: err.message,
  });
});

// Socket.IO Real-Time Messaging & Notification Rooms
io.on('connection', (socket) => {
  console.log(`[Socket Connected]: ${socket.id}`);

  socket.on('join_application', (applicationId) => {
    socket.join(`app:${applicationId}`);
    console.log(`[Socket] Client ${socket.id} joined app:${applicationId}`);
  });

  socket.on('send_message', (payload) => {
    io.to(`app:${payload.applicationId}`).emit('new_message', payload);
    io.to(`app:${payload.applicationId}`).emit('notification', {
      type: 'NEW_MESSAGE',
      title: `New message from ${payload.senderName || 'Consultant'}`,
      body: payload.text || 'Sent an attachment / voice note',
      applicationId: payload.applicationId,
    });
  });

  socket.on('apostille_slot_opened', (payload) => {
    io.to(`app:${payload.applicationId}`).emit('notification', {
      type: 'APOSTILLE_SLOT_OPEN',
      title: 'MOFA Apostille Appointment Slot Open!',
      body: payload.statusMessage,
      applicationId: payload.applicationId,
    });
  });

  socket.on('disconnect', () => {
    console.log(`[Socket Disconnected]: ${socket.id}`);
  });
});

const PORT = process.env.PORT || 5000;
server.listen(PORT, () => {
  console.log(`====================================================`);
  console.log(` Visa Assist Backend running on http://localhost:${PORT}`);
  console.log(` MongoDB Database: ${process.env.MONGODB_URI || 'mongodb://localhost:27017/visa_assist'}`);
  console.log(`====================================================`);
});
