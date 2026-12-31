import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  socket_io.Socket? socket;
  static const String serverUrl = 'https://online-ludo-ixg3.onrender.com';
  final List<MapEntry<String, dynamic>> _pendingEvents = [];
  bool _isConnecting = false;
  String? _lastUserId;
  String? _lastRoomCode;

  void connectToServer({
    required String userId,
    required Function(String, List<String>, int) onRoomUpdated,
    required Function(bool, String) onTurnUpdate,
    required Function(String, int, int, int) onPlayerMoved,
    required Function(String) onGameStatus,
    required Function(String, int) onDiceRolled,
    required Function(Map<String, dynamic>) onStateSnapshot,
    Function(String)? onConnectionError,
  }) {
    final existing = socket;
    if (existing != null) {
      _removeGameListeners(existing);
      _attachGameListeners(
        existing,
        userId: userId,
        onRoomUpdated: onRoomUpdated,
        onTurnUpdate: onTurnUpdate,
        onPlayerMoved: onPlayerMoved,
        onGameStatus: onGameStatus,
        onDiceRolled: onDiceRolled,
        onStateSnapshot: onStateSnapshot,
        onConnectionError: onConnectionError,
      );
      if (existing.connected) {
        _isConnecting = false;
        _flushPendingEvents();
      }
      return;
    }

    final newSocket = socket_io.io(
      serverUrl,
      socket_io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .build(),
    );
    socket = newSocket;
    _isConnecting = true;

    newSocket.onConnect((_) {
      _isConnecting = false;
      debugPrint('Connected to Online Ludo server');
      final hasQueuedJoin = _pendingEvents.any((event) => event.key == 'joinRoom');
      if (!hasQueuedJoin && _lastUserId != null && _lastRoomCode != null) {
        newSocket.emit('joinRoom', {'userId': _lastUserId, 'roomCode': _lastRoomCode});
      }
      _flushPendingEvents();
    });
    newSocket.onDisconnect((_) {
      _isConnecting = true;
      debugPrint('Disconnected from Online Ludo server');
    });
    _attachGameListeners(
      newSocket,
      userId: userId,
      onRoomUpdated: onRoomUpdated,
      onTurnUpdate: onTurnUpdate,
      onPlayerMoved: onPlayerMoved,
      onGameStatus: onGameStatus,
      onDiceRolled: onDiceRolled,
      onStateSnapshot: onStateSnapshot,
      onConnectionError: onConnectionError,
    );
    newSocket.connect();
  }

  void _removeGameListeners(socket_io.Socket target) {
    for (final event in [
      'roomUpdated',
      'turnUpdate',
      'playerMoved',
      'gameStatus',
      'diceRolled',
      'stateSnapshot',
      'connect_error',
    ]) {
      target.off(event);
    }
  }

  void _attachGameListeners(
    socket_io.Socket target, {
    required String userId,
    required Function(String, List<String>, int) onRoomUpdated,
    required Function(bool, String) onTurnUpdate,
    required Function(String, int, int, int) onPlayerMoved,
    required Function(String) onGameStatus,
    required Function(String, int) onDiceRolled,
    required Function(Map<String, dynamic>) onStateSnapshot,
    Function(String)? onConnectionError,
  }) {
    target.on('connect_error', (error) {
      debugPrint('Socket connection error: $error');
      onConnectionError?.call(error?.toString() ?? 'অজানা সংযোগ সমস্যা');
    });
    target.on('stateSnapshot', (data) {
      if (data is Map) onStateSnapshot(Map<String, dynamic>.from(data));
    });
    target.on('roomUpdated', (data) {
      if (data is! Map) return;
      final roomCode = data['roomCode']?.toString() ?? '';
      if (roomCode.isNotEmpty) _lastRoomCode = roomCode;
      final rawPlayers = data['players'];
      final players = rawPlayers is List
          ? rawPlayers.map((player) => player.toString()).toList()
          : <String>[];
      onRoomUpdated(roomCode, players, (data['totalPlayers'] as num?)?.toInt() ?? players.length);
    });
    target.on('turnUpdate', (data) {
      if (data is! Map) return;
      final activePlayer = data['activePlayer']?.toString() ?? '';
      onTurnUpdate(activePlayer == userId, activePlayer);
    });
    target.on('playerMoved', (data) {
      if (data is! Map) return;
      final color = data['color']?.toString() ?? '';
      final rawIndex = data['gutiIndex'];
      final rawPosition = data['newPosition'];
      final rawDice = data['diceValue'];
      // Never default a missing pawn index to zero: that can animate a
      // completely different pawn when the server sends a partial payload.
      if (!const {'green', 'yellow', 'blue', 'red'}.contains(color) ||
          rawIndex is! num ||
          rawPosition is! num ||
          rawDice is! num) {
        debugPrint('Ignored malformed playerMoved event: $data');
        return;
      }
      final gutiIndex = rawIndex.toInt();
      final newPosition = rawPosition.toInt();
      final diceValue = rawDice.toInt();
      if (gutiIndex < 0 || gutiIndex > 3 ||
          newPosition < 0 || newPosition > 57 ||
          diceValue < 1 || diceValue > 6) {
        debugPrint('Ignored out-of-range playerMoved event: $data');
        return;
      }
      onPlayerMoved(color, gutiIndex, newPosition, diceValue);
    });
    target.on('gameStatus', (data) {
      if (data is Map) onGameStatus(data['message']?.toString() ?? '');
    });
    target.on('diceRolled', (data) {
      if (data is! Map) return;
      onDiceRolled(
        data['playerId']?.toString() ?? '',
        (data['diceValue'] as num?)?.toInt() ?? 1,
      );
    });
  }

  void _emitWhenConnected(String event, Map<String, dynamic> data) {
    final current = socket;
    if (current?.connected == true) {
      current!.emit(event, data);
    } else if (event == 'createRoom' || event == 'joinRoom') {
      _pendingEvents.add(MapEntry(event, data));
      if (current == null && !_isConnecting) {
        debugPrint('Socket is not initialized; room request queued: $event');
      }
    } else {
      // Never replay a stale dice roll or token move after reconnect.
      debugPrint('Dropped $event because the socket is disconnected; wait for room resync.');
    }
  }

  void _flushPendingEvents() {
    final current = socket;
    if (current?.connected != true) return;
    while (_pendingEvents.isNotEmpty) {
      final event = _pendingEvents.removeAt(0);
      current!.emit(event.key, event.value);
    }
  }

  void createRoom(String userId, int totalPlayers, {String preferredColor = 'blue'}) {
    _lastUserId = userId;
    _lastRoomCode = null;
    _emitWhenConnected('createRoom', {
      'userId': userId,
      'totalPlayers': totalPlayers,
      'preferredColor': preferredColor,
    });
  }

  void joinRoom(String userId, String roomCode, {String preferredColor = 'blue'}) {
    _lastUserId = userId;
    _lastRoomCode = roomCode;
    _emitWhenConnected('joinRoom', {
      'userId': userId,
      'roomCode': roomCode,
      'preferredColor': preferredColor,
    });
  }

  void skipTurn(String roomCode) {
    _emitWhenConnected('skipTurn', {'roomCode': roomCode});
  }

  void sendDiceRoll(String roomCode) {
    _emitWhenConnected('rollDice', {'roomCode': roomCode});
  }

  void sendMove(
    String roomCode,
    String color,
    int gutiIndex,
    int nextPos,
    int diceValue,
  ) {
    _emitWhenConnected('moveGuti', {
      'roomCode': roomCode,
      'color': color,
      'gutiIndex': gutiIndex,
      'nextPosition': nextPos,
      'diceValue': diceValue,
    });
  }

  void disconnect() {
    _pendingEvents.clear();
    socket?.disconnect();
    socket?.dispose();
    socket = null;
    _isConnecting = false;
  }
}
