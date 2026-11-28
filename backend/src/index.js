require('dotenv').config();
const express = require('express');
const http = require('http');
const cors = require('cors');
const { Server } = require('socket.io');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: { origin: '*', methods: ['GET', 'POST', 'PATCH'] },
});

app.use(cors());
app.use(express.json());

// Health check for Flutter & Postman
app.get('/api/health', (req, res) => {
  res.json({
    service: 'visa-assist-backend',
    status: 'ok',
    timestamp: new Date().toISOString(),
  });
});

// Socket.IO Real-Time Messaging & Notification Rooms
io.on('connection', (socket) => {
  socket.on('join_application', (applicationId) => {
    socket.join(`app:${applicationId}`);
  });

  socket.on('send_message', (payload) => {
    io.to(`app:${payload.applicationId}`).emit('new_message', payload);
    io.to(`app:${payload.applicationId}`).emit('notification', {
      type: 'NEW_MESSAGE',
      title: `New message from ${payload.senderName}`,
      body: payload.textContent || 'Sent an attachment / voice note',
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
});

const PORT = process.env.PORT || 5000;
server.listen(PORT, () => {
  console.log(`Visa Assist Backend running on http://localhost:${PORT}`);
});
