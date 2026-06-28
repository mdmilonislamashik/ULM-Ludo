import 'package:flutter/material.dart';
import '../services/socket_service.dart';
import 'ludo_screen.dart';

// ক্লাসের নাম হুবহু 'HomeScreen' হতে হবে যেন main.dart একে খুঁজে পায়
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SocketService _socketService = SocketService();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _roomCodeController = TextEditingController();

  int _selectedPlayers = 2; // ডিফল্ট ২ জন প্লেয়ার

  @override
  void initState() {
    super.initState();
    // স্ক্রিন ওপেন হওয়ার সাথে সাথে সকেট লিসেনার সেটআপ করা
    _initSocketListeners();
  }

  void _initSocketListeners() {
    // এখানে শুধু কানেকশন বা প্রাথমিক লিসেনার হ্যান্ডেল করতে পারেন
    // লুলো স্ক্রিনে যাওয়ার পর বিস্তারিত লিসেনার একটিভেট হবে
  }

  void _handleCreateRoom() {
    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('অনুগ্রহ করে আপনার নাম লিখুন!')),
      );
      return;
    }

    // সকেট সার্ভিস চালু করা এবং রুম তৈরি করা
    _socketService.connectToServer(
      userId: username,
      onRoomUpdated: (roomCode, players) {
        // রুম আপডেট হলে সরাসরি লুলো স্ক্রিনে নিয়ে যাবে
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LudoScreen(
              userId: username,
              roomCode: roomCode,
              totalPlayers: _selectedPlayers,
              allPlayers: players,
            ),
          ),
        );
      },
      onTurnUpdate: (_, __) {},
      onPlayerMoved: (_, __, ___, ____) {},
      onGameStatus: (_) {},
      onDiceRolled: (_, __) {},
    );

    // মেথড কল করা
    _socketService.createRoom(username, _selectedPlayers);
    debugPrint('Room Created by $username with $_selectedPlayers players');
  }

  void _handleJoinRoom() {
    final username = _usernameController.text.trim();
    final roomCode = _roomCodeController.text.trim();

    if (username.isEmpty || roomCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('নাম এবং রুম কোড দুটিই দেওয়া আবশ্যক!')),
      );
      return;
    }

    _socketService.connectToServer(
      userId: username,
      onRoomUpdated: (code, players) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LudoScreen(
              userId: username,
              roomCode: code,
              totalPlayers: players.length, // সার্ভার থেকে আসা প্লেয়ার সংখ্যা
              allPlayers: players,
            ),
          ),
        );
      },
      onTurnUpdate: (_, __) {},
      onPlayerMoved: (_, __, ___, ____) {},
      onGameStatus: (_) {},
      onDiceRolled: (_, __) {},
    );

    // মেথড কল করা
    _socketService.joinRoom(username, roomCode);
    debugPrint('$username Joining Room: $roomCode');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Online Ludo Master'),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.casino, size: 80, color: Colors.deepPurple),
                const SizedBox(height: 30),

                // ইউজারনেম ইনপুট ফীল্ড
                TextField(
                  controller: _usernameController,
                  decoration: const InputDecoration(
                    labelText: 'আপনার নাম',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 20),

                // প্লেয়ার সংখ্যা সিলেক্ট করার ড্রপডাউন
                DropdownButtonFormField<int>(
                  value: _selectedPlayers,
                  decoration: const InputDecoration(
                    labelText: 'মোট প্লেয়ার সংখ্যা',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.group),
                  ),
                  items: [2, 3, 4].map((int value) {
                    return DropdownMenuItem<int>(
                      value: value,
                      child: Text('$value জন প্লেয়ার'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => _selectedPlayers = val ?? 2);
                  },
                ),
                const SizedBox(height: 20),

                // রুম তৈরি করার বাটন
                ElevatedButton(
                  onPressed: _handleCreateRoom,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('নতুন রুম তৈরি করুন',
                      style: TextStyle(fontSize: 16)),
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20.0),
                  child: Row(
                    children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text('অথবা'),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),
                ),

                // জয়েন করার জন্য রুম কোড ইনপুট ফীল্ড
                TextField(
                  controller: _roomCodeController,
                  decoration: const InputDecoration(
                    labelText: 'রুম কোড (কোড দিয়ে জয়েন করুন)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.vpn_key),
                  ),
                ),
                const SizedBox(height: 20),

                // রুমে জয়েন করার বাটন
                OutlinedButton(
                  onPressed: _handleJoinRoom,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    side: const BorderSide(color: Colors.deepPurple, width: 2),
                    foregroundColor: Colors.deepPurple,
                  ),
                  child: const Text('রুম কোড দিয়ে জয়েন করুন',
                      style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _roomCodeController.dispose();
    super.dispose();
  }
}
