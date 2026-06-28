import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  socket_io.Socket? socket;

  void connectToServer({
    required String userId,
    required Function(String, List<String>) onRoomUpdated,
    required Function(bool, String) onTurnUpdate,
    required Function(String, int, int, int) onPlayerMoved,
    required Function(String) onGameStatus,
    required Function(String, int) onDiceRolled,
  }) {
    // আপনার ব্যাকএন্ড সার্ভারের URL (প্রয়োজন অনুযায়ী পরিবর্তন করে নেবেন)
    socket = socket_io.io(
        'http://localhost:3000',
        socket_io.OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .build());

    socket?.connect();

    socket?.onConnect((_) {
      debugPrint('সকেট সার্ভারের সাথে সফলভাবে সংযুক্ত হয়েছে!');
      socket?.emit('joinGame', {'userId': userId});
    });

    socket?.onDisconnect((_) {
      debugPrint('সকেট সার্ভার থেকে বিচ্ছিন্ন হয়েছে!');
    });

    // সার্ভার থেকে আসা ইভেন্ট লিসেনার সমূহ
    socket?.on('roomUpdated', (data) {
      String roomCode = data['roomCode'] ?? '';
      List<String> players = List<String>.from(data['players'] ?? []);
      onRoomUpdated(roomCode, players);
    });

    socket?.on('turnUpdate', (data) {
      String activePlayer = data['activePlayer'] ?? '';
      bool isMyTurn = activePlayer == userId;
      onTurnUpdate(isMyTurn, activePlayer);
    });

    socket?.on('playerMoved', (data) {
      String color = data['color'] ?? '';
      int gutiIndex = data['gutiIndex'] ?? 0;
      int newPosition = data['newPosition'] ?? 0;
      int diceValue = data['diceValue'] ?? 1;
      onPlayerMoved(color, gutiIndex, newPosition, diceValue);
    });

    socket?.on('gameStatus', (data) {
      onGameStatus(data['message'] ?? '');
    });

    socket?.on('diceRolled', (data) {
      String playerId = data['playerId'] ?? '';
      int diceValue = data['diceValue'] ?? 1;
      onDiceRolled(playerId, diceValue);
    });
  }

  // ➕ Home Screen থেকে রুম তৈরি করার জন্য মেথড
  void createRoom(String userId, int totalPlayers) {
    if (socket != null && socket!.connected) {
      socket?.emit('createRoom', {
        'userId': userId,
        'totalPlayers': totalPlayers,
      });
    } else {
      debugPrint('Error: সকেট কানেক্টেড নেই!');
    }
  }

  // ➕ Home Screen থেকে রুমে জয়েন করার জন্য মেথড
  void joinRoom(String userId, String roomCode) {
    if (socket != null && socket!.connected) {
      socket?.emit('joinRoom', {
        'userId': userId,
        'roomCode': roomCode,
      });
    } else {
      debugPrint('Error: সকেট কানেক্টেড নেই!');
    }
  }

  void sendDiceRoll(int diceValue) {
    if (socket != null && socket!.connected) {
      socket?.emit('rollDice', {'diceValue': diceValue});
    }
  }

  void sendMove(String color, int gutiIndex, int nextPos, int diceValue) {
    if (socket != null && socket!.connected) {
      socket?.emit('moveGuti', {
        'color': color,
        'gutiIndex': gutiIndex,
        'nextPosition': nextPos,
        'diceValue': diceValue,
      });
    }
  }

  void disconnect() {
    socket?.disconnect();
  }
}
