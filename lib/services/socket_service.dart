import 'package:socket_io_client/socket_io_client.dart' as IO;

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  IO.Socket? socket;
  String? currentRoom;

  // মিলন, আপনার পিসির লোকাল আইপি এবং পোর্ট এখানে বসানো হয়েছে
  final String serverUrl = "http://10.0.2.2:38031";

  void connectToServer({
    required String userId,
    required Function(String roomCode, List<String> players) onRoomUpdated,
    required Function(bool isMyTurn, String activePlayer) onTurnUpdate,
    required Function(
            String color, int gutiIndex, int newPosition, int diceValue)
        onPlayerMoved,
    required Function(String status) onGameStatus,
  }) {
    if (socket != null && socket!.connected) return;

    socket = IO.io(
        serverUrl,
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .build());

    socket!.connect();

    socket!.onConnect((_) {
      print("সার্ভারের সাথে সফলভাবে কানেক্টেড!");
      socket!.emit('register_user', {'userId': userId});
    });

    // রুমের প্লেয়ার লিস্ট আপডেট
    socket!.on('room_update', (data) {
      currentRoom = data['roomCode'];
      List<String> players = List<String>.from(data['players']);
      onRoomUpdated(currentRoom!, players);
    });

    // গেমের টার্ন আপডেট
    socket!.on('turn_update', (data) {
      bool isMyTurn = data['activePlayer'] == userId;
      onTurnUpdate(isMyTurn, data['activePlayer']);
    });

    // যেকোনো প্লেয়ারের ঘুঁটি মুভমেন্ট (লুডু কিং স্টাইল)
    socket!.on('player_moved', (data) {
      onPlayerMoved(
        data['color'],
        data['gutiIndex'],
        data['newPosition'],
        data['diceValue'],
      );
    });

    socket!.on('game_status', (data) {
      onGameStatus(data['message']);
    });
  }

  // রুম তৈরি করা (Create Room)
  void createRoom(int maxPlayers) {
    if (socket == null) return;
    socket!.emit('create_room', {'maxPlayers': maxPlayers});
  }

  // রুমে জয়েন করা (Join Room)
  void joinRoom(String roomCode) {
    if (socket == null) return;
    socket!.emit('join_room', {'roomCode': roomCode});
  }

  // চাল দেওয়ার পর সার্ভারে পাঠানো
  void sendMove(String color, int gutiIndex, int newPosition, int diceValue) {
    if (currentRoom == null || socket == null) return;
    socket!.emit('make_move', {
      'roomCode': currentRoom,
      'color': color,
      'gutiIndex': gutiIndex,
      'newPosition': newPosition,
      'diceValue': diceValue,
    });
  }
}
