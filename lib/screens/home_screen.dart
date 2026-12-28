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
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _roomCodeController = TextEditingController();

  int _selectedPlayers = 2;
  bool _isConnecting = false;
  bool _hasNavigated = false;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _connect({required bool create}) {
    final username = _usernameController.text.trim();
    final roomCode = _roomCodeController.text.trim();

    if (username.isEmpty) {
      _showMessage('প্রথমে আপনার নাম লিখুন।');
      return;
    }
    if (!create && !RegExp(r'^\d{4}$').hasMatch(roomCode)) {
      _showMessage('সঠিক ৪ সংখ্যার রুম কোড লিখুন।');
      return;
    }
    if (_isConnecting) return;

    setState(() {
      _isConnecting = true;
      _hasNavigated = false;
    });

    _socketService.connectToServer(
      userId: username,
      onRoomUpdated: (code, players) {
        if (!mounted || _hasNavigated || code.isEmpty) return;
        // A room update is broadcast to every member. Only navigate once.
        _hasNavigated = true;
        setState(() => _isConnecting = false);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => LudoScreen(
              userId: username,
              roomCode: code,
              totalPlayers: create ? _selectedPlayers : players.length,
              allPlayers: players,
            ),
          ),
        );
      },
      onTurnUpdate: (_, __) {},
      onPlayerMoved: (_, __, ___, ____) {},
      onGameStatus: (message) {
        if (message.isNotEmpty) {
          if (mounted) setState(() => _isConnecting = false);
          _showMessage(message);
        }
      },
      onDiceRolled: (_, __) {},
    );

    if (create) {
      _socketService.createRoom(username, _selectedPlayers);
    } else {
      _socketService.joinRoom(username, roomCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFF5B35B5);
    return Scaffold(
      backgroundColor: const Color(0xFFF5F2FC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF32166F), Color(0xFF7650D5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x332F176C),
                          blurRadius: 22,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.casino_rounded, color: Colors.white, size: 66),
                        SizedBox(height: 12),
                        Text(
                          'ONLINE LUDO',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'বন্ধুদের সঙ্গে খেলুন, আনন্দ ভাগ করুন',
                          style: TextStyle(color: Color(0xFFE9E1FF), fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Text(
                    'খেলা শুরু করুন',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _usernameController,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 18,
                    decoration: InputDecoration(
                      counterText: '',
                      labelText: 'আপনার নাম',
                      prefixIcon: const Icon(Icons.person_outline),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    value: _selectedPlayers,
                    decoration: InputDecoration(
                      labelText: 'রুমে মোট খেলোয়াড়',
                      prefixIcon: const Icon(Icons.groups_2_outlined),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: [2, 3, 4]
                        .map((value) => DropdownMenuItem(
                              value: value,
                              child: Text('$value জন খেলোয়াড়'),
                            ))
                        .toList(),
                    onChanged: _isConnecting
                        ? null
                        : (value) => setState(() => _selectedPlayers = value ?? 2),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _isConnecting ? null : () => _connect(create: true),
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text('নতুন রুম তৈরি করুন'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: purple,
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14),
                          child: Text('অথবা রুমে যোগ দিন'),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                  ),
                  TextField(
                    controller: _roomCodeController,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    decoration: InputDecoration(
                      counterText: '',
                      labelText: '৪ সংখ্যার রুম কোড',
                      prefixIcon: const Icon(Icons.key_rounded),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: _isConnecting ? null : () => _connect(create: false),
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('রুম কোড দিয়ে যোগ দিন'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: purple,
                        side: const BorderSide(color: purple, width: 1.5),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  if (_isConnecting) ...[
                    const SizedBox(height: 18),
                    const Center(child: CircularProgressIndicator()),
                    const SizedBox(height: 8),
                    const Center(child: Text('সার্ভারের সঙ্গে সংযোগ হচ্ছে…')),
                  ],
                  const SizedBox(height: 24),
                  const Text(
                    'নোট: খেলা শুরু হতে নির্ধারিত সংখ্যক খেলোয়াড়ের যোগ দেওয়া প্রয়োজন।',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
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
