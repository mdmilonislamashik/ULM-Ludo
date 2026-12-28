const express = require('express');
const http = require('http');
const { Server } = require('socket.io');

const app = express();
const server = http.createServer(app);

app.get('/', (_req, res) => {
  res.status(200).send('Online Ludo Server is running successfully!');
});

const io = new Server(server, {
  cors: { origin: '*', methods: ['GET', 'POST'] },
});

const rooms = new Map();
const COLORS = ['blue', 'red', 'green', 'yellow'];

function emitRoomStatus(room) {
  io.to(room.roomCode).emit('roomUpdated', {
    roomCode: room.roomCode,
    players: room.players.map((player) => player.userId),
    totalPlayers: room.maxPlayers,
  });
}

function emitTurn(room) {
  if (room.players.length < 2) return;
  const activePlayer = room.players[room.currentTurn]?.userId;
  io.to(room.roomCode).emit('turnUpdate', { activePlayer });
}

function sendStatus(socket, message) {
  socket.emit('gameStatus', { message });
}

io.on('connection', (socket) => {
  console.log('Player connected:', socket.id);

  socket.on('createRoom', (data = {}) => {
    const userId = String(data.userId || '').trim();
    const maxPlayers = Number(data.totalPlayers || 2);
    if (!userId || ![2, 3, 4].includes(maxPlayers)) {
      return sendStatus(socket, 'নাম অথবা প্লেয়ার সংখ্যা সঠিক নয়।');
    }

    let roomCode;
    do {
      roomCode = String(Math.floor(1000 + Math.random() * 9000));
    } while (rooms.has(roomCode));

    const room = {
      roomCode,
      maxPlayers,
      players: [{ userId, socketId: socket.id }],
      currentTurn: 0,
      pendingDice: null,
      positions: Object.fromEntries(COLORS.map((color) => [color, [0, 0, 0, 0]])),
    };
    rooms.set(roomCode, room);
    socket.data.roomCode = roomCode;
    socket.join(roomCode);
    emitRoomStatus(room);
    sendStatus(socket, 'রুম তৈরি হয়েছে। অন্য খেলোয়াড়দের যোগ দেওয়ার অপেক্ষায়…');
  });

  socket.on('joinRoom', (data = {}) => {
    const roomCode = String(data.roomCode || '').trim();
    const userId = String(data.userId || '').trim();
    const room = rooms.get(roomCode);

    if (!userId) return sendStatus(socket, 'আপনার নাম লিখুন।');
    if (!room) return sendStatus(socket, 'রুম কোডটি সঠিক নয়।');
    if (room.players.some((player) => player.userId === userId)) {
      return sendStatus(socket, 'এই নামে একজন খেলোয়াড় ইতিমধ্যে রুমে আছেন।');
    }
    if (room.players.length >= room.maxPlayers) {
      return sendStatus(socket, 'রুমটি পূর্ণ!');
    }

    room.players.push({ userId, socketId: socket.id });
    socket.data.roomCode = roomCode;
    socket.join(roomCode);
    emitRoomStatus(room);

    if (room.players.length === room.maxPlayers) {
      io.to(roomCode).emit('gameStatus', { message: 'সব খেলোয়াড় যোগ দিয়েছেন। খেলা শুরু!' });
      setTimeout(() => {
        if (rooms.get(roomCode) === room && room.players.length === room.maxPlayers) emitTurn(room);
      }, 300);
    }
  });

  socket.on('rollDice', (data = {}) => {
    const room = rooms.get(String(data.roomCode || socket.data.roomCode || ''));
    if (!room || room.players.length !== room.maxPlayers) {
      return sendStatus(socket, 'সব খেলোয়াড় যোগ দেওয়ার পর দান চালুন।');
    }
    const active = room.players[room.currentTurn];
    if (!active || active.socketId !== socket.id) {
      return sendStatus(socket, 'এখন আপনার চাল নয়।');
    }
    if (room.pendingDice !== null) return sendStatus(socket, 'আগে ঘুঁটি চালুন।');

    const diceValue = Math.floor(Math.random() * 6) + 1;
    room.pendingDice = { playerId: active.userId, diceValue };
    io.to(room.roomCode).emit('diceRolled', {
      playerId: active.userId,
      diceValue,
    });
  });

  socket.on('skipTurn', (data = {}) => {
    const room = rooms.get(String(data.roomCode || socket.data.roomCode || ''));
    if (!room || room.pendingDice === null) return sendStatus(socket, 'আগে দান চালুন।');
    const active = room.players[room.currentTurn];
    if (!active || active.socketId !== socket.id || room.pendingDice.playerId !== active.userId) {
      return sendStatus(socket, 'এখন আপনার চাল নয়।');
    }
    const diceValue = room.pendingDice.diceValue;
    room.pendingDice = null;
    if (diceValue !== 6) room.currentTurn = (room.currentTurn + 1) % room.players.length;
    emitTurn(room);
  });

  socket.on('moveGuti', (data = {}) => {
    const room = rooms.get(String(data.roomCode || socket.data.roomCode || ''));
    if (!room || room.pendingDice === null) return sendStatus(socket, 'আগে দান চালুন।');

    const active = room.players[room.currentTurn];
    if (!active || active.socketId !== socket.id ||
        room.pendingDice.playerId !== active.userId) {
      return sendStatus(socket, 'এখন আপনার চাল নয়।');
    }

    const gutiIndex = Number(data.gutiIndex);
    const nextPosition = Number(data.nextPosition);
    const diceValue = Number(data.diceValue);
    const color = COLORS[room.currentTurn];

    if (data.color !== color || !Number.isInteger(gutiIndex) ||
        gutiIndex < 0 || gutiIndex > 3) {
      return sendStatus(socket, 'ঘুঁটির চালটি গ্রহণ করা যায়নি। আবার চেষ্টা করুন।');
    }

    const currentPosition = room.positions[color][gutiIndex];
    const expectedPosition = currentPosition === 0
      ? (diceValue === 6 ? 1 : -1)
      : currentPosition + diceValue;

    if (diceValue !== room.pendingDice.diceValue ||
        !Number.isInteger(nextPosition) || nextPosition !== expectedPosition ||
        nextPosition < 1 || nextPosition > 57) {
      return sendStatus(socket, 'ঘুঁটির চালটি গ্রহণ করা যায়নি। আবার চেষ্টা করুন।');
    }

    room.positions[color][gutiIndex] = nextPosition;
    const safeZones = [1, 9, 14, 22, 27, 35, 40, 48];
    if (!safeZones.includes(nextPosition)) {
      for (const otherColor of COLORS) {
        if (otherColor === color) continue;
        room.positions[otherColor] = room.positions[otherColor].map((position) =>
          position === nextPosition ? 0 : position
        );
      }
    }

    io.to(room.roomCode).emit('playerMoved', {
      color,
      gutiIndex,
      newPosition: nextPosition,
      diceValue,
    });

    room.pendingDice = null;
    if (diceValue !== 6) room.currentTurn = (room.currentTurn + 1) % room.players.length;
    emitTurn(room);
  });

  socket.on('disconnect', () => {
    const roomCode = socket.data.roomCode;
    const room = rooms.get(roomCode);
    if (room) {
      room.players = room.players.filter((player) => player.socketId !== socket.id);
      if (room.players.length === 0) {
        rooms.delete(roomCode);
      } else {
        room.currentTurn = room.currentTurn % room.players.length;
        room.pendingDice = null;
        emitRoomStatus(room);
        emitTurn(room);
      }
    }
    console.log('Player disconnected:', socket.id);
  });
});

const PORT = process.env.PORT || 38031;
server.listen(PORT, '0.0.0.0', () => {
  console.log(`Online Ludo server listening on port ${PORT}`);
});
