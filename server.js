// server.js এর একদম শুরুতে app.use এর নিচে এটি দিন:
app.get('/', (req, res) => {
  res.send('Online Ludo Server is running successfully!');
});
const express = require('express');
const http = require('http');
const { Server } = require('socket.io');

const app = express();
const server = http.createServer(app);

// CORS এবং সকেট কনফিগারেশন
const io = new Server(server, {
    cors: {
        origin: "*",
        methods: ["GET", "POST"]
    }
});

let rooms = {};

io.on('connection', (socket) => {
    console.log(`🔌 নতুন প্লেয়ার কানেক্ট হয়েছে: ${socket.id}`);

    // ফ্লাটারের SocketService এর সাথে ইভেন্ট নাম মিলানো হলো
    socket.on('createRoom', (data) => {
        const roomCode = Math.floor(1000 + Math.random() * 9000).toString();
        
        rooms[roomCode] = {
            roomCode: roomCode,
            players: [data.userId], // ইউজার আইডি সেভ রাখা
            maxPlayers: data.totalPlayers || 2,
            currentTurn: 0
        };

        socket.join(roomCode);
        console.log(`🏠 রুম তৈরি: ${roomCode} বাই ${data.userId}`);
        
        socket.emit('roomUpdated', {
            roomCode: roomCode,
            players: rooms[roomCode].players
        });
    });

    socket.on('joinRoom', (data) => {
        const { roomCode, userId } = data;
        
        if (rooms[roomCode]) {
            if (rooms[roomCode].players.length < rooms[roomCode].maxPlayers) {
                rooms[roomCode].players.push(userId);
                socket.join(roomCode);
                
                io.to(roomCode).emit('roomUpdated', {
                    roomCode: roomCode,
                    players: rooms[roomCode].players
                });
            } else {
                socket.emit('gameStatus', { message: "⚠️ রুমটি ফুল!" });
            }
        } else {
            socket.emit('gameStatus', { message: "❌ ভুল রুম কোড!" });
        }
    });

    socket.on('moveGuti', (data) => {
        socket.to(data.roomCode).emit('playerMoved', data);
    });

    socket.on('disconnect', () => {
        console.log(`❌ ডিসকানেক্ট: ${socket.id}`);
    });
});

// রেন্ডার বা যেকোনো হোস্টিংয়ের জন্য পোর্ট সেটআপ
const PORT = process.env.PORT || 38031;
server.listen(PORT, '0.0.0.0', () => {
    console.log(`🚀 সার্ভার রানিং পোর্ট ${PORT}-এ`);
});