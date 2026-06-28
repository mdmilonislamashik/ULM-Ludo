const express = require('express');
const http = require('http');
const { Server } = require('socket.io');

const app = express();
const server = http.createServer(app);

// 🌐 CORS সবার জন্য ওপেন করা হলো (মোবাইল ও এমুলেটর কানেক্ট হওয়ার জন্য)
const io = new Server(server, {
    cors: {
        origin: "*",
        methods: ["GET", "POST"]
    }
});

// রুমের প্লেয়ার এবং টার্ন ট্র্যাকিং অবজেক্ট (ডায়নামিক রুম সাপোর্ট)
let rooms = {};

io.on('connection', (socket) => {
    console.log(`🔌 নতুন প্লেয়ার কানেক্ট হয়েছে। সকেট আইডি: ${socket.id}`);

    // ১. ইউজার রেজিস্টার (অ্যাপের সাথে সিঙ্কড)
    socket.on('register_user', (data) => {
        console.log(`👤 ইউজার আইডি রেজিস্টার হচ্ছে: ${data.userId}`);
    });

    // রুম তৈরি করা (Create Room)
    socket.on('create_room', (data) => {
        // একটি র‍্যান্ডম ৪ ডিজিটের রুম কোড জেনারেট করা
        const roomCode = Math.floor(1000 + Math.random() * 9000).toString();
        
        rooms[roomCode] = {
            roomCode: roomCode,
            players: [socket.id], // প্রথম প্লেয়ার (যে রুম তৈরি করেছে)
            maxPlayers: data.maxPlayers || 2,
            currentTurn: 0
        };

        socket.join(roomCode);
        console.log(`🏠 নতুন রুম তৈরি হয়েছে! কোড: ${roomCode} (প্লেয়ার সংখ্যা: ${data.maxPlayers})`);
        
        // অ্যাপে রুম আপডেট পাঠানো
        socket.emit('room_update', {
            roomCode: roomCode,
            players: rooms[roomCode].players
        });
    });

    // রুমে জয়েন করা (Join Room)
    socket.on('join_room', (data) => {
        const roomCode = data.roomCode;
        
        if (rooms[roomCode]) {
            const room = rooms[roomCode];
            
            if (room.players.length < room.maxPlayers) {
                if (!room.players.includes(socket.id)) {
                    room.players.push(socket.id);
                }
                
                socket.join(roomCode);
                console.log(`➕ প্লেয়ার ${socket.id} জয়েন করেছে রুম: ${roomCode}`);

                // রুমের সবাইকে প্লেয়ার লিস্ট আপডেট পাঠানো
                io.to(roomCode).emit('room_update', {
                    roomCode: roomCode,
                    players: room.players
                });

                // যদি রুম ফুল হয়ে যায়, তবে খেলা শুরু করার সিগন্যাল পাঠানো
                if (room.players.length === room.maxPlayers) {
                    io.to(roomCode).emit('game_status', { message: "🎲 গেম শুরু হয়েছে! শুভকামনা।" });
                    
                    // প্রথম টার্ন পাঠানো (অ্যাপের onTurnUpdate ইভেন্টের সাথে মিল রেখে)
                    io.to(roomCode).emit('turn_update', {
                        activePlayer: room.players[room.currentTurn]
                    });
                    console.log(`🚀 গেম শুরু হয়েছে রুম ${roomCode}-এ! প্রথম চাল: ${room.players[room.currentTurn]}`);
                }
            } else {
                socket.emit('game_status', { message: "⚠️ রুমটি ইতিমধ্যে পূর্ণ হয়ে গেছে!" });
            }
        } else {
            socket.emit('game_status', { message: "❌ ভুল রুম কোড! আবার চেষ্টা করুন।" });
        }
    });

    // ২. ঘুঁটি চালার লাইভ সিঙ্ক লজিক (লুডু কিং স্টাইল)
    socket.on('make_move', (data) => {
        const roomCode = data.roomCode;
        if (!rooms[roomCode]) return;

        const room = rooms[roomCode];

        // নিশ্চিত করা যে কারেন্ট একটিভ প্লেয়ারই চাল দিচ্ছে
        if (room.players[room.currentTurn] === socket.id) {
            console.log(`🎲 চাল এসেছে রুম [${roomCode}] -> কালার: ${data.color}, ঘুঁটি: ${data.gutiIndex}, নতুন পজিশন: ${data.newPosition}, পয়েন্ট: ${data.diceValue}`);

            // রুমের বাকি সবাইকে চালের লাইভ ডাটা পাঠানো
            socket.to(roomCode).emit('player_moved', {
                color: data.color,
                gutiIndex: data.gutiIndex,
                newPosition: data.newPosition,
                diceValue: data.diceValue
            });

            // চাল দেওয়া শেষ, এবার টার্ন পরবর্তী প্লেয়ারের কাছে পাঠানো
            room.currentTurn = (room.currentTurn + 1) % room.players.length;

            // সবাইকে নতুন টার্ন আপডেট পাঠানো
            io.to(roomCode).emit('turn_update', {
                activePlayer: room.players[room.currentTurn]
            });
            console.log(`🔄 টার্ন পরিবর্তন। এখন চালের পালা: ${room.players[room.currentTurn]}`);
        } else {
            console.log(`⚠️ ভুল প্লেয়ার চাল দেওয়ার চেষ্টা করেছে: ${socket.id}`);
        }
    });

    // ৩. ডিসকানেক্ট হ্যান্ডলার
    socket.on('disconnect', () => {
        console.log(`❌ প্লেয়ার ডিসকানেক্ট হয়েছে: ${socket.id}`);
        
        // সব রুম চেক করে ডিসকানেক্টেড প্লেয়ারকে রিমুভ করা
        Object.keys(rooms).forEach((roomCode) => {
            let room = rooms[roomCode];
            if (room.players.includes(socket.id)) {
                room.players = room.players.filter(id => id !== socket.id);
                io.to(roomCode).emit('room_update', {
                    roomCode: roomCode,
                    players: room.players
                });
                io.to(roomCode).emit('game_status', { message: "😢 একজন প্লেয়ার লিভ নিয়েছেন!" });
                room.currentTurn = 0;
                
                // রুমে কেউ না থাকলে রুমটি ডিলিট করে দেওয়া
                if (room.players.length === 0) {
                    delete rooms[roomCode];
                    console.log(`🗑️ খালি হওয়ায় রুম ${roomCode} ডিলিট করা হয়েছে।`);
                }
            }
        });
    });
});

// 🛑 আপনার কাঙ্ক্ষিত পোর্ট ৩৮০৩১ এবং গ্লোবাল হোস্ট বাইন্ডিং
const PORT = 38031;
server.listen(PORT, '0.0.0.0', () => {
    console.log(`🚀 লুডু ব্যাকএন্ড সার্ভার চালু হয়েছে পোর্ট: ${PORT}-এ`);
});