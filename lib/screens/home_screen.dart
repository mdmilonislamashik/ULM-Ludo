import 'dart:async';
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
  bool _playWithComputer = true;
  bool _playWithComputer = true;
  int _selectedBots = 1;
  bool _isConnecting = false;
  bool _hasNavigated = false;
  Timer? _connectionTimeout;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF25264A),
      ));
  }

  void _startComputerGame() {
    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      _showMessage('প্রথমে আপনার নাম লিখুন।');
      return;
    }
    final players = <String>[
      username,
      for (var i = 1; i <= _selectedBots; i++) 'কম্পিউটার $i',
    ];
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LudoScreen(
        userId: username,
        roomCode: 'OFFLINE',
        totalPlayers: players.length,
        allPlayers: players,
        isComputerMode: true,
      ),
    ));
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
      onRoomUpdated: (code, players, totalPlayers) {
        if (!mounted || _hasNavigated || code.isEmpty) return;
        _connectionTimeout?.cancel();
        _connectionTimeout = null;
        _hasNavigated = true;
        setState(() => _isConnecting = false);
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => LudoScreen(
            userId: username,
            roomCode: code,
            totalPlayers: totalPlayers,
            allPlayers: players,
          ),
        ));
      },
      onTurnUpdate: (_, __) {},
      onPlayerMoved: (_, __, ___, ____) {},
      onGameStatus: (message) {
        if (message.isNotEmpty) {
          _connectionTimeout?.cancel();
          _connectionTimeout = null;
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

    _connectionTimeout?.cancel();
    _connectionTimeout = Timer(const Duration(seconds: 18), () {
      if (!mounted || !_isConnecting || _hasNavigated) return;
      _socketService.disconnect();
      setState(() => _isConnecting = false);
      _showMessage('সার্ভারের সঙ্গে সংযোগ করা যায়নি। ইন্টারনেট পরীক্ষা করে আবার চেষ্টা করুন।');
    });
  }

  InputDecoration _fieldDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF8D7BE8)),
      filled: true,
      fillColor: const Color(0xFF191B3A),
      labelStyle: const TextStyle(color: Color(0xFFB8B7D5)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Color(0xFF35365D)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Color(0xFF9D8BFF), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF9B85FF);
    return Scaffold(
      backgroundColor: const Color(0xFF0D1026),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF17183B), Color(0xFF0B1022), Color(0xFF17112F)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 470),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.auto_awesome, color: Color(0xFFFFD66B), size: 16),
                        SizedBox(width: 7),
                        Text('PREMIUM ONLINE EXPERIENCE',
                          style: TextStyle(color: Color(0xFFC9C2F7), fontSize: 10,
                            letterSpacing: 2.1, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF5743A8), Color(0xFF28265D), Color(0xFF171B43)],
                        ),
                        border: Border.all(color: const Color(0xFF8B7BE0).withOpacity(.55)),
                        boxShadow: const [
                          BoxShadow(color: Color(0x665F49D6), blurRadius: 34, offset: Offset(0, 16)),
                          BoxShadow(color: Color(0xFF080B1D), blurRadius: 0, offset: Offset(0, 7)),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 94, height: 94,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFFE7A0), Color(0xFFFFB84D), Color(0xFFD97828)],
                              ),
                              boxShadow: [
                                BoxShadow(color: const Color(0xFFFFC45E).withOpacity(.4), blurRadius: 25, spreadRadius: 2),
                                const BoxShadow(color: Color(0xFF633A25), offset: Offset(0, 7), blurRadius: 0),
                              ],
                            ),
                            child: const Icon(Icons.casino_rounded, size: 58, color: Color(0xFF47245F)),
                          ),
                          const SizedBox(height: 20),
                          const Text('ULM LUDO',
                            style: TextStyle(color: Colors.white, fontSize: 31,
                              fontWeight: FontWeight.w900, letterSpacing: 3)),
                          const SizedBox(height: 7),
                          const Text('PLAY • CONNECT • ENJOY',
                            style: TextStyle(color: Color(0xFFD5D0FF), fontSize: 11,
                              letterSpacing: 2, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 20),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8, runSpacing: 8,
                            children: const [
                              _FeaturePill(icon: Icons.people_alt_rounded, label: 'বন্ধুদের সঙ্গে'),
                              _FeaturePill(icon: Icons.flash_on_rounded, label: 'রিয়েল-টাইম'),
                              _FeaturePill(icon: Icons.workspace_premium_rounded, label: 'প্রিমিয়াম বোর্ড'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text('আপনার গেম সেটআপ করুন',
                      style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    const Text('নাম লিখে নতুন রুম তৈরি করুন অথবা কোড দিয়ে যোগ দিন।',
                      style: TextStyle(color: Color(0xFFA9AAC8), fontSize: 12)),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _usernameController,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 18,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      decoration: _fieldDecoration('আপনার নাম', Icons.person_outline_rounded).copyWith(counterText: ''),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: const Color(0xFF202247), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF6658A5))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Text('আপনি কার সঙ্গে খেলবেন?', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(child: _ModeChoice(icon: Icons.smart_toy_rounded, label: 'কম্পিউটার / AI', selected: _playWithComputer, onTap: () => setState(() => _playWithComputer = true))),
                          const SizedBox(width: 10),
                          Expanded(child: _ModeChoice(icon: Icons.people_alt_rounded, label: 'মানুষ / অনলাইন', selected: !_playWithComputer, onTap: () => setState(() => _playWithComputer = false))),
                        ]),
                        const SizedBox(height: 8),
                        Text(_playWithComputer ? 'AI প্রতিপক্ষের সঙ্গে অফলাইনে খেলুন।' : 'বন্ধু বা অন্য অনলাইন খেলোয়াড়ের সঙ্গে খেলুন।', style: const TextStyle(color: Color(0xFFB8B7D5), fontSize: 12)),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    if (_playWithComputer) Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF202247),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF6658A5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(children: [
                            Icon(Icons.smart_toy_rounded, color: Color(0xFFFFD77A)),
                            SizedBox(width: 9),
                            Text('কম্পিউটারের সঙ্গে খেলুন',
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                          ]),
                          const SizedBox(height: 7),
                          const Text('আপনি একজন খেলোয়াড়, বাকি ১–৩ জন AI প্রতিপক্ষ।',
                            style: TextStyle(color: Color(0xFFB8B7D5), fontSize: 12)),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<int>(
                            value: _selectedBots,
                            dropdownColor: const Color(0xFF202247),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            decoration: _fieldDecoration('কম্পিউটার প্রতিপক্ষ', Icons.computer_rounded),
                            items: [1, 2, 3].map((value) => DropdownMenuItem(
                              value: value, child: Text('$value জন কম্পিউটার'),
                            )).toList(),
                            onChanged: (value) => setState(() => _selectedBots = value ?? 1),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _startComputerGame,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('কম্পিউটারের সঙ্গে খেলুন'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF7959E8),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_playWithComputer) ...[
                    if (!_playWithComputer) ...[
                    const SizedBox(height: 22),
                    const Row(children: [
                      Expanded(child: Divider(color: Color(0xFF3A3B60))),
                      Padding(padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('অনলাইন মাল্টিপ্লেয়ার', style: TextStyle(color: Color(0xFFA6A5C6), fontSize: 12))),
                      Expanded(child: Divider(color: Color(0xFF3A3B60))),
                    ]),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      value: _selectedPlayers,
                      dropdownColor: const Color(0xFF202247),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      decoration: _fieldDecoration('মোট খেলোয়াড়', Icons.groups_rounded),
                      items: [2, 3, 4].map((value) => DropdownMenuItem(
                        value: value, child: Text('$value জন খেলোয়াড়'),
                      )).toList(),
                      onChanged: _isConnecting ? null : (value) =>
                        setState(() => _selectedPlayers = value ?? 2),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 58,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFB5A1FF), Color(0xFF7656E8), Color(0xFF5638B7)],
                          ),
                          boxShadow: const [
                            BoxShadow(color: Color(0x665D46D2), blurRadius: 18, offset: Offset(0, 7)),
                            BoxShadow(color: Color(0xFF38277C), offset: Offset(0, 4), blurRadius: 0),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: _isConnecting ? null : () => _connect(create: true),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          label: const Text('নতুন রুম তৈরি করুন'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 23),
                    Row(children: const [
                      Expanded(child: Divider(color: Color(0xFF3A3B60))),
                      Padding(padding: EdgeInsets.symmetric(horizontal: 14),
                        child: Text('অথবা রুমে যোগ দিন', style: TextStyle(color: Color(0xFFA6A5C6), fontSize: 12))),
                      Expanded(child: Divider(color: Color(0xFF3A3B60))),
                    ]),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _roomCodeController,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, letterSpacing: 5),
                      decoration: _fieldDecoration('৪ সংখ্যার রুম কোড', Icons.key_rounded).copyWith(counterText: ''),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 54,
                      child: OutlinedButton.icon(
                        onPressed: _isConnecting ? null : () => _connect(create: false),
                        icon: const Icon(Icons.login_rounded),
                        label: const Text('রুম কোড দিয়ে যোগ দিন'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFD7D0FF),
                          side: const BorderSide(color: Color(0xFF8171CC), width: 1.3),
                          backgroundColor: const Color(0xFF242448).withOpacity(.7),
                          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
                        ),
                      ),
                    ),
                    if (_isConnecting) ...[
                      const SizedBox(height: 20),
                      const Center(child: CircularProgressIndicator(color: accent)),
                      const SizedBox(height: 9),
                      const Center(child: Text('সার্ভারের সঙ্গে সংযোগ হচ্ছে…',
                        style: TextStyle(color: Color(0xFFC9C4E8)))),
                    ],
                    const SizedBox(height: 25),
                    ],
                    const Text('ULM LUDO  •  ONLINE MULTIPLAYER',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF77799D), fontSize: 10,
                        letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _connectionTimeout?.cancel();
    _usernameController.dispose();
    _roomCodeController.dispose();
    super.dispose();
  }
}

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeaturePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.10),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(.18)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: const Color(0xFFFFD77A), size: 14),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _ModeChoice extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeChoice({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF7959E8) : const Color(0xFF191B3A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFFD2C5FF) : const Color(0xFF45466D),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? Colors.white : const Color(0xFFB8B7D5), size: 25),
            const SizedBox(height: 7),
            Text(label, textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600)),
            if (selected) ...[
              const SizedBox(height: 5),
              const Icon(Icons.check_circle, color: Color(0xFFFFD77A), size: 15),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModeChoice extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModeChoice({required this.icon, required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF7959E8) : const Color(0xFF191B3A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: selected ? const Color(0xFFD2C5FF) : const Color(0xFF45466D)),
      ),
      child: Column(children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 6),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
        if (selected) const Icon(Icons.check_circle, color: Color(0xFFFFD77A), size: 15),
      ]),
    ),
  );
}
