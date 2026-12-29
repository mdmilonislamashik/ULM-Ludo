import 'dart:async';
import 'package:flutter/material.dart';
import '../services/guest_data_service.dart';
import 'notification_center_screen.dart';
import '../services/socket_service.dart';
import 'ludo_screen.dart';
import 'feature_pages_screen.dart';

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
  int _selectedLocalPlayers = 2;
  bool _playWithComputer = true;
  bool _playLocalMultiplayer = false;
  final List<TextEditingController> _localNameControllers =
      List.generate(3, (index) => TextEditingController());
  int _selectedBots = 1;
  String _selectedHomeColor = 'blue';
  String _selectedBoardTheme = 'royal';
  String _opponentCorner = 'auto';

  String _oppositeCorner(String color) => const {'blue':'yellow','yellow':'blue','green':'red','red':'green'}[color]!;

  List<String> _computerSeatColors() {
    final opponent = _opponentCorner == 'auto' ? _oppositeCorner(_selectedHomeColor) : _opponentCorner;
    final remaining = ['green','yellow','blue','red'].where((c) => c != _selectedHomeColor && c != opponent);
    return [_selectedHomeColor, opponent, ...remaining];
  }
  bool _isConnecting = false;
  bool _hasNavigated = false;
  Timer? _connectionTimeout;
  Map<String, dynamic>? _savedGame;
  int _notificationCount = 0;

  @override
  void initState() {
    super.initState();
    _loadGuestData();
  }

  Future<void> _loadGuestData() async {
    final saved = await GuestDataService.loadGame();
    final notifications = await GuestDataService.loadNotifications();
    if (!mounted) return;
    setState(() {
      _savedGame = saved;
      _notificationCount = notifications.length;
    });
  }

  void _openNotifications() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => const NotificationCenterScreen(),
    )).then((_) => _loadGuestData());
  }

  void _resumeSavedGame() {
    final data = _savedGame;
    if (data == null) return;
    final players = (data['allPlayers'] as List?)?.map((e) => e.toString()).toList() ?? <String>[];
    if (players.isEmpty) {
      _showMessage('সেভ করা গেমের খেলোয়াড়ের তথ্য পাওয়া যায়নি।');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LudoScreen(
        userId: data['userId']?.toString() ?? players.first,
        roomCode: data['roomCode']?.toString() ?? 'OFFLINE',
        totalPlayers: (data['totalPlayers'] as num?)?.toInt() ?? players.length,
        allPlayers: players,
        isComputerMode: data['isComputerMode'] == true,
        isLocalMultiplayer: data['isLocalMultiplayer'] == true,
        preferredColor: data['preferredColor']?.toString() ?? 'blue',
        boardTheme: data['boardTheme']?.toString() ?? 'royal',
        playerColors: (data['playerColors'] as List?)?.map((e) => e.toString()).toList(),
        resumeData: data,
      ),
    )).then((_) => _loadGuestData());
  }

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

  void _startLocalMultiplayerGame() {
    final firstName = _usernameController.text.trim();
    if (firstName.isEmpty) {
      _showMessage('প্রথম খেলোয়াড়ের নাম লিখুন।');
      return;
    }
    final players = <String>[firstName];
    for (var i = 0; i < _selectedLocalPlayers - 1; i++) {
      final name = _localNameControllers[i].text.trim();
      if (name.isEmpty) {
        _showMessage('খেলোয়াড় ${i + 2}-এর নাম লিখুন।');
        return;
      }
      if (players.any((player) => player.toLowerCase() == name.toLowerCase())) {
        _showMessage('প্রত্যেক খেলোয়াড়ের নাম আলাদা দিন।');
        return;
      }
      players.add(name);
    }
    final seats = _computerSeatColors().take(players.length).toList();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LudoScreen(
        userId: firstName,
        roomCode: 'LOCAL',
        totalPlayers: players.length,
        allPlayers: players,
        isLocalMultiplayer: true,
        preferredColor: _selectedHomeColor,
        boardTheme: _selectedBoardTheme,
        playerColors: seats,
      ),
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
        preferredColor: _selectedHomeColor,
        boardTheme: _selectedBoardTheme,
        playerColors: _computerSeatColors(),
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
            preferredColor: _selectedHomeColor,
            boardTheme: _selectedBoardTheme,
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
      onStateSnapshot: (_) {},
    );

    if (create) {
      _socketService.createRoom(username, _selectedPlayers, preferredColor: _selectedHomeColor);
    } else {
      _socketService.joinRoom(username, roomCode, preferredColor: _selectedHomeColor);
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
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.auto_awesome, color: Color(0xFFFFD66B), size: 16),
                        SizedBox(width: 7),
                        Text('ULM LUDO  •  PREMIUM GAME LOBBY',
                          style: TextStyle(color: Color(0xFFC9C2F7), fontSize: 10.5,
                            letterSpacing: 1.8, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _openNotifications,
                          icon: const Icon(Icons.notifications_active_outlined, size: 18),
                          label: Text('নোটিফিকেশন ${_notificationCount > 0 ? '($_notificationCount)' : ''}'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFD7D0FF),
                            side: const BorderSide(color: Color(0xFF8171CC)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (_savedGame != null) ...[
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1B3B3A),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF65D8B4)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.save_rounded, color: Color(0xFF8BFFD5)),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text('আগের গেম সেভ আছে',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            ),
                            FilledButton(
                              onPressed: _resumeSavedGame,
                              child: const Text('চালিয়ে যান'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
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
                            width: 100, height: 100,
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
                            style: TextStyle(color: Colors.white, fontSize: 33,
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
                    const SizedBox(height: 25),
                    const Text('গেম লবি',
                      style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    const Text('আপনার পছন্দের মোড বেছে নিয়ে খেলা শুরু করুন।',
                      style: TextStyle(color: Color(0xFFA9AAC8), fontSize: 12)),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const FeatureRoadmapScreen()),
                      ),
                      icon: const Icon(Icons.dashboard_customize_rounded),
                      label: const Text('সব গেম ফিচার ও আলাদা পেজ দেখুন'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFD7D0FF),
                        side: const BorderSide(color: Color(0xFF8171CC)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _usernameController,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 18,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      decoration: _fieldDecoration('আপনার নাম', Icons.person_outline_rounded).copyWith(counterText: ''),
                    ),
                    const SizedBox(height: 14),
                    _HomeCustomizer(selectedColor: _selectedHomeColor, selectedTheme: _selectedBoardTheme,
                      onColorChanged: (v) => setState(() => _selectedHomeColor = v),
                      onThemeChanged: (v) => setState(() => _selectedBoardTheme = v)),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: const Color(0xFF1B1E40), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF7868C5), width: 1.2), boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 18, offset: Offset(0, 7))]),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Text('আপনি কার সঙ্গে খেলবেন?', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(child: _ModeChoice(icon: Icons.smart_toy_rounded, label: 'কম্পিউটার', selected: _playWithComputer, onTap: () => setState(() { _playWithComputer = true; _playLocalMultiplayer = false; }))),
                          const SizedBox(width: 7),
                          Expanded(child: _ModeChoice(icon: Icons.people_alt_rounded, label: 'এক ফোনে', selected: _playLocalMultiplayer, onTap: () => setState(() { _playWithComputer = false; _playLocalMultiplayer = true; }))),
                          const SizedBox(width: 7),
                          Expanded(child: _ModeChoice(icon: Icons.wifi_rounded, label: 'অনলাইন', selected: !_playWithComputer && !_playLocalMultiplayer, onTap: () => setState(() { _playWithComputer = false; _playLocalMultiplayer = false; }))),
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
                            Expanded(child: Text('কম্পিউটারের সঙ্গে খেলুন',
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800))),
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
                          DropdownButtonFormField<String>(
                            value: _opponentCorner,
                            dropdownColor: const Color(0xFF202247),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            decoration: _fieldDecoration('প্রথম কম্পিউটারের কর্নার', Icons.swap_horiz_rounded),
                            items: [
                              const DropdownMenuItem(value: 'auto', child: Text('অটোমেটিক বিপরীত কর্নার')),
                              ...['blue','red','green','yellow'].where((c) => c != _selectedHomeColor).map((c) =>
                                DropdownMenuItem(value: c, child: Text({'blue':'নীল কর্নার','red':'লাল কর্নার','green':'সবুজ কর্নার','yellow':'হলুদ কর্নার'}[c]!))),
                            ],
                            onChanged: (value) => setState(() => _opponentCorner = value ?? 'auto'),
                          ),
                          const SizedBox(height: 7),
                          Text(_opponentCorner == 'auto'
                            ? 'আপনার কর্নার: $_selectedHomeColor • প্রথম AI থাকবে ঠিক বিপরীত কর্নারে।'
                            : 'প্রথম AI-এর কর্নার আপনি নিজে নির্বাচন করেছেন। বাকি AI-রা অবশিষ্ট কর্নারে বসবে।',
                            style: const TextStyle(color: Color(0xFFB8B7D5), fontSize: 11)),
                          const SizedBox(height: 12),
                          _ComputerCornerPreview(
                            seatColors: _computerSeatColors().take(_selectedBots + 1).toList(),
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
                    if (_playLocalMultiplayer) Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF202247),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF62CFA8)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(children: [
                            Icon(Icons.groups_rounded, color: Color(0xFF8CFFD0)),
                            SizedBox(width: 9),
                            Expanded(child: Text('একই ফোনে অফলাইন মাল্টিপ্লেয়ার',
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800))),
                          ]),
                          const SizedBox(height: 7),
                          const Text('২–৪ জন মানুষ একই ডিভাইসে পালাক্রমে খেলবেন। ইন্টারনেট লাগবে না।',
                            style: TextStyle(color: Color(0xFFB8B7D5), fontSize: 12)),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<int>(
                            value: _selectedLocalPlayers,
                            dropdownColor: const Color(0xFF202247),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            decoration: _fieldDecoration('মোট মানুষ খেলোয়াড়', Icons.groups_rounded),
                            items: [2, 3, 4].map((value) => DropdownMenuItem(
                              value: value, child: Text('$value জন মানুষ'),
                            )).toList(),
                            onChanged: (value) => setState(() => _selectedLocalPlayers = value ?? 2),
                          ),
                          const SizedBox(height: 12),
                          for (var i = 0; i < _selectedLocalPlayers - 1; i++) ...[
                            TextField(
                              controller: _localNameControllers[i],
                              textCapitalization: TextCapitalization.words,
                              maxLength: 18,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                              decoration: _fieldDecoration('খেলোয়াড় ${i + 2}-এর নাম', Icons.person_outline_rounded).copyWith(counterText: ''),
                            ),
                            const SizedBox(height: 8),
                          ],
                          _ComputerCornerPreview(
                            seatColors: _computerSeatColors().take(_selectedLocalPlayers).toList(),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _startLocalMultiplayerGame,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('একই ফোনে খেলা শুরু করুন'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF159B73),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_playWithComputer && !_playLocalMultiplayer) ...[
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
    for (final controller in _localNameControllers) { controller.dispose(); }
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
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 13),
        decoration: BoxDecoration(
          gradient: selected ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF987BFF), Color(0xFF6545D4)]) : null,
          color: selected ? null : const Color(0xFF191B3A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFFD2C5FF) : const Color(0xFF45466D),
            width: selected ? 1.6 : 1,
          ),
          boxShadow: selected ? const [BoxShadow(color: Color(0x557B5BEE), blurRadius: 14, offset: Offset(0, 5))] : const [],
        ),
        child: Column(
          children: [
            Container(width: 42, height: 42,
              decoration: BoxDecoration(color: Colors.white.withOpacity(selected ? .18 : .07), borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: selected ? Colors.white : const Color(0xFFB8B7D5), size: 23)),
            const SizedBox(height: 8),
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

class _HomeCustomizer extends StatelessWidget {
  final String selectedColor, selectedTheme;
  final ValueChanged<String> onColorChanged, onThemeChanged;
  const _HomeCustomizer({required this.selectedColor, required this.selectedTheme, required this.onColorChanged, required this.onThemeChanged});
  static const colors = <String, Color>{
    'blue': Color(0xFF2589E8), 'red': Color(0xFFE64B54),
    'green': Color(0xFF19A66A), 'yellow': Color(0xFFF2B92C),
  };
  @override
  Widget build(BuildContext context) {
    const themes = <String, String>{'royal':'রয়্যাল', 'nature':'নেচার', 'ocean':'ওশান', 'galaxy':'গ্যালাক্সি'};
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF202247), borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF7668B8)),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0,7))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.palette_rounded, color: Color(0xFFFFD77A)), SizedBox(width:9),
          Expanded(child: Text('আপনার ঘর ও বোর্ড সাজান', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize:16)))]),
        const SizedBox(height:6),
        const Text('কোন রঙের ঘর এবং কোন ছবির থিম ব্যবহার করবেন বেছে নিন।',
          style: TextStyle(color: Color(0xFFB8B7D5), fontSize:12)),
        const SizedBox(height:14),
        const Text('আপনার ঘরের রঙ', style: TextStyle(color: Color(0xFFE9E6FF), fontWeight: FontWeight.w700)),
        const SizedBox(height:9),
        Wrap(spacing:8, runSpacing:8, children: colors.entries.map((e) {
          final selected = selectedColor == e.key;
          final label = e.key == 'blue' ? 'নীল' : e.key == 'red' ? 'লাল' : e.key == 'green' ? 'সবুজ' : 'হলুদ';
          return InkWell(onTap: () => onColorChanged(e.key), borderRadius: BorderRadius.circular(13),
            child: AnimatedContainer(duration: const Duration(milliseconds:180),
              padding: const EdgeInsets.symmetric(horizontal:12, vertical:10),
              decoration: BoxDecoration(color:e.value.withOpacity(selected ? .3 : .12),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color:selected ? Colors.white : e.value, width:selected ? 2 : 1)),
              child: Row(mainAxisSize:MainAxisSize.min, children:[
                Container(width:18,height:18,decoration:BoxDecoration(shape:BoxShape.circle,
                  gradient:LinearGradient(colors:[Colors.white.withOpacity(.8),e.value,Color.lerp(e.value,Colors.black,.3)!]))),
                const SizedBox(width:7), Text(label,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700)),
                if(selected) const Icon(Icons.check_circle,color:Colors.white,size:16),
              ])));
        }).toList()),
        const SizedBox(height:15),
        const Text('ছবির থিম নির্বাচন', style: TextStyle(color: Color(0xFFE9E6FF), fontWeight: FontWeight.w700)),
        const SizedBox(height:9),
        Wrap(spacing:8,runSpacing:8,children:themes.entries.map((e) {
          final selected = selectedTheme == e.key;
          final palette = e.key == 'nature' ? const [Color(0xFF1A8055),Color(0xFF8BCB78)]
            : e.key == 'ocean' ? const [Color(0xFF075985),Color(0xFF38BDF8)]
            : e.key == 'galaxy' ? const [Color(0xFF38206E),Color(0xFFB06CFF)]
            : const [Color(0xFF6C4A9B),Color(0xFFE6B96B)];
          return InkWell(onTap:()=>onThemeChanged(e.key),borderRadius:BorderRadius.circular(12),
            child:Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),
              decoration:BoxDecoration(gradient:LinearGradient(colors:palette),borderRadius:BorderRadius.circular(12),
                border:Border.all(color:selected?Colors.white:Colors.white.withOpacity(.25),width:selected?2:1)),
              child:Row(mainAxisSize:MainAxisSize.min,children:[
                Icon(e.key=='nature'?Icons.forest_rounded:e.key=='ocean'?Icons.waves_rounded:e.key=='galaxy'?Icons.nightlight_round:Icons.workspace_premium_rounded,color:Colors.white,size:17),
                const SizedBox(width:6),Text(e.value,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800)),
                if(selected)const Icon(Icons.check,color:Colors.white,size:15),
              ])));
        }).toList()),
      ]),
    );
  }
}


class _ComputerCornerPreview extends StatelessWidget {
  final List<String> seatColors;
  const _ComputerCornerPreview({required this.seatColors});

  static const _names = <String, String>{
    'green': 'সবুজ', 'yellow': 'হলুদ', 'blue': 'নীল', 'red': 'লাল',
  };
  static const _colors = <String, Color>{
    'green': Color(0xFF18A66A), 'yellow': Color(0xFFF2BD32),
    'blue': Color(0xFF278BE8), 'red': Color(0xFFE64B54),
  };

  @override
  Widget build(BuildContext context) {
    const cornerByCell = <int, String>{0:'green', 2:'yellow', 6:'blue', 8:'red'};
    final seats = <String, String>{};
    for (var i = 0; i < seatColors.length; i++) {
      seats[seatColors[i]] = i == 0 ? 'আপনি' : 'AI $i';
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF171936),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF5C528D)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('বোর্ডে খেলোয়াড়দের অবস্থান',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
        const SizedBox(height: 9),
        AspectRatio(
          aspectRatio: 1.8,
          child: GridView.count(
            crossAxisCount: 3,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            mainAxisSpacing: 5,
            crossAxisSpacing: 5,
            children: List.generate(9, (index) {
              final colorName = cornerByCell[index];
              if (colorName == null) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [Color(0xFF51447D), Color(0xFF292447)]),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF8B7AC8).withOpacity(.6)),
                  ),
                  child: index == 4
                    ? const Center(child: Icon(Icons.casino_rounded, color: Color(0xFFFFD77A), size: 25))
                    : const SizedBox.shrink(),
                );
              }
              final accent = _colors[colorName]!;
              final role = seats[colorName];
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color.lerp(accent, Colors.white, .18)!, accent, Color.lerp(accent, Colors.black, .28)!]),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: role == null ? Colors.white24 : Colors.white, width: role == null ? 1 : 1.7),
                  boxShadow: [BoxShadow(color: accent.withOpacity(.25), blurRadius: 7, offset: const Offset(0, 3))],
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(role == 'আপনি' ? Icons.person_rounded : role != null ? Icons.smart_toy_rounded : Icons.home_rounded,
                    color: Colors.white, size: 17),
                  const SizedBox(height: 2),
                  Text(role ?? _names[colorName]!, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                ]),
              );
            }),
          ),
        ),
        const SizedBox(height: 5),
        const Text('কোণাগুলোতে আপনার ও AI-এর আসন দেখানো হচ্ছে।',
          style: TextStyle(color: Color(0xFFB8B7D5), fontSize: 10)),
      ]),
    );
  }
}
