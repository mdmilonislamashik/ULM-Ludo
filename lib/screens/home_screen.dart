import 'package:flutter/material.dart';
import '../services/socket_service.dart';
import 'ludo_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SocketService _socketService = SocketService();
  int _selectedPlayers = 2;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _roomCodeController = TextEditingController();

  String _roomCode = "";
  List<String> _waitingPlayers = [];
  bool _inWaitingArea = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = "Player_${100 + DateTime.now().millisecond}";
  }

  void _setupSocket() {
    _socketService.connectToServer(
      userId: _nameController.text.trim(),
      onRoomUpdated: (roomCode, players) {
        setState(() {
          _roomCode = roomCode;
          _waitingPlayers = players;
          _inWaitingArea = true;
        });

        // প্লেয়ার সংখ্যা ফিলাপ হলে অটো গেম স্ক্রিনে নিয়ে যাবে
        if (players.length == _selectedPlayers) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => LudoScreen(
                userId: _nameController.text.trim(),
                roomCode: _roomCode,
                totalPlayers: _selectedPlayers,
                allPlayers: players,
              ),
            ),
          );
        }
      },
      onTurnUpdate: (_, __) {},
      onPlayerMoved: (_, __, ___, ____) {},
      onGameStatus: (_) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple.shade900, Colors.indigo.shade800],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: _inWaitingArea ? _buildWaitingArea() : _buildMainMenu(),
          ),
        ),
      ),
    );
  }

  // ১. মেইন মেনু ইউআই
  Widget _buildMainMenu() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.casino, size: 90, color: Colors.amber.shade600),
        const SizedBox(height: 10),
        const Text("লুডু কিং মাল্টিপ্লেয়ার",
            style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
        const SizedBox(height: 30),

        // নাম ইনপুট
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: TextField(
            controller: _nameController,
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.person),
                hintText: "আপনার নাম লিখুন",
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(15)),
          ),
        ),
        const SizedBox(height: 15),

        // প্লেয়ার সংখ্যা
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("প্লেয়ার সংখ্যা সিলেক্ট করুন:",
                    style: TextStyle(fontWeight: FontWeight.bold)),
                DropdownButton<int>(
                  value: _selectedPlayers,
                  items: [2, 3, 4]
                      .map((p) =>
                          DropdownMenuItem(value: p, child: Text("$p Players")))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedPlayers = val!),
                )
              ],
            ),
          ),
        ),
        const SizedBox(height: 30),

        // ক্রিয়েট রুম বাটন
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50)),
          onPressed: () {
            _setupSocket();
            _socketService.createRoom(_selectedPlayers);
          },
          icon: const Icon(Icons.add_box),
          label: const Text("রুম তৈরি করুন (Create Room)",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 15),

        // জয়েন রুম সেকশন
        Row(
          children: [
            Expanded(
              child: Card(
                child: TextField(
                  controller: _roomCodeController,
                  decoration: const InputDecoration(
                      hintText: "রুম কোড দিন",
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 15)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(100, 50)),
              onPressed: () {
                if (_roomCodeController.text.trim().isEmpty) return;
                _setupSocket();
                _socketService.joinRoom(_roomCodeController.text.trim());
              },
              child: const Text("Join"),
            ),
          ],
        ),
      ],
    );
  }

  // ২. ওয়েটিং এরিয়া ইউআই (লুডু কিং-এর মতো বন্ধুরা জয়েন করার জায়গা)
  Widget _buildWaitingArea() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text("বন্ধুদের সাথে শেয়ার করুন",
            style: TextStyle(color: Colors.white, fontSize: 18)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
          decoration: BoxDecoration(
              color: Colors.amber.shade700,
              borderRadius: BorderRadius.circular(15)),
          child: Text("রুম কোড: $_roomCode",
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
        ),
        const SizedBox(height: 40),
        const CircularProgressIndicator(color: Colors.white),
        const SizedBox(height: 20),
        Text(
            "প্লেয়ার যুক্ত হচ্ছে (${_waitingPlayers.length}/$_selectedPlayers)...",
            style: const TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 20),
        Card(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _waitingPlayers.length,
            itemBuilder: (context, i) => ListTile(
              leading:
                  const Icon(Icons.account_circle, color: Colors.deepPurple),
              title: Text(_waitingPlayers[i],
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing:
                  const Text("Ready ✅", style: TextStyle(color: Colors.green)),
            ),
          ),
        )
      ],
    );
  }
}
