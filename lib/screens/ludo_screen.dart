import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../services/socket_service.dart';

class LudoScreen extends StatefulWidget {
  final String userId;
  final String roomCode;
  final int totalPlayers;
  final List<String> allPlayers;

  const LudoScreen({
    super.key,
    required this.userId,
    required this.roomCode,
    required this.totalPlayers,
    required this.allPlayers,
  });

  @override
  State<LudoScreen> createState() => _LudoScreenState();
}

class _LudoScreenState extends State<LudoScreen> {
  final SocketService _socketService = SocketService();
  final int maxPosition = 57;

  // ৪টি কালারের ঘুঁটি ট্র্যাকিং (০ মানে হোমে বা লকড আছে)
  final Map<String, List<int>> _gutiPositions = {
    'green': [0, 0, 0, 0],
    'yellow': [0, 0, 0, 0],
    'blue': [0, 0, 0, 0],
    'red': [0, 0, 0, 0],
  };

  // প্লেয়ারদের কালার অ্যাসাইনমেন্ট ও নিজের কালার ভেরিয়েবল
  late List<String> colorsList;
  late String myColor;
  late int _selectedTotalPlayers;

  int _diceValue = 1;
  bool _isMyTurn = false;
  bool _isRolling = false;
  bool _hasRolledDice = false;
  String _statusMessage = "গেম শুরু হয়েছে!";
  Timer? _diceTimer;

  @override
  void initState() {
    super.initState();

    _selectedTotalPlayers = widget.totalPlayers;
    colorsList = ['blue', 'red', 'green', 'yellow'];

    // অল প্লেয়ার লিস্টে নিজের পজিশন অনুযায়ী কালার নির্ধারণ
    int myIndex = widget.allPlayers.indexOf(widget.userId);
    myColor = colorsList[myIndex == -1 ? 0 : myIndex];

    _listenGameEvents();
  }

  void _listenGameEvents() {
    _socketService.connectToServer(
      userId: widget.userId,
      onRoomUpdated: (roomCode, players, totalPlayers) {},
      onTurnUpdate: (isMyTurn, activePlayer) {
        setState(() {
          _isMyTurn = isMyTurn;
          _hasRolledDice = false;
          _statusMessage = isMyTurn
              ? "আপনার চাল! দান চালুন। 🎲"
              : "$activePlayer এর চালের অপেক্ষা...";
        });
      },
      onPlayerMoved: (color, gutiIndex, newPosition, diceValue) {
        // প্রতিপক্ষ বা নিজের চালের রিয়েল-টাইম আপডেট এখানে হ্যান্ডেল হবে
        _animateDice(diceValue, () {
          setState(() {
            _gutiPositions[color]![gutiIndex] = newPosition;
            _checkGutiCut(color, newPosition); // ঘুঁটি কাটার চেক (Kill Logic)
          });
        });
      },
      onGameStatus: (status) {
        setState(() => _statusMessage = status);
      },
      onDiceRolled: (playerId, diceValue) {
        _animateDice(diceValue, () {
          if (!mounted) return;
          if (playerId == widget.userId) {
            setState(() {
              _hasRolledDice = true;
              final hasMove = List.generate(4, (i) => i)
                  .any((i) => _isGutiMovable(myColor, i, diceValue));
              _statusMessage = hasMove
                  ? (diceValue == 6
                      ? "ছক্কা! একটি ঘুঁটি বেছে নিন। ✨"
                      : "হাইলাইট করা ঘুঁটি বেছে নিন।")
                  : "এই দানে কোনো ঘুঁটি চালানো যাবে না।";
            });
            final hasMove = List.generate(4, (i) => i)
                .any((i) => _isGutiMovable(myColor, i, diceValue));
            if (!hasMove) {
              _socketService.skipTurn(widget.roomCode);
            }
          }
        });
      },
    );
  }

  // ⚔️ ঘুঁটি কাটার লজিক (লুডু কিং স্টাইল)
  void _checkGutiCut(String movingColor, int targetPosition) {
    // লুডুর সেফ জোন পজিশন বা স্টার ঘরগুলো
    List<int> safeZones = [1, 9, 14, 22, 27, 35, 40, 48];
    if (safeZones.contains(targetPosition)) return;

    _gutiPositions.forEach((color, positions) {
      if (color != movingColor) {
        for (int i = 0; i < 4; i++) {
          if (positions[i] == targetPosition && positions[i] > 0) {
            setState(() {
              _gutiPositions[color]![i] = 0; // ঘুঁটি কাটা গেল এবং হোমে ফেরত গেল
              _statusMessage = "💥 ${color.toUpperCase()} এর ঘুঁটি কাটা গেছে!";
            });
          }
        }
      }
    });
  }

  void _animateDice(int finalValue, VoidCallback onComplete) {
    _diceTimer?.cancel();
    if (!mounted) return;
    setState(() => _isRolling = true);
    var counter = 0;
    _diceTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _diceValue = Random().nextInt(6) + 1);
      counter++;
      if (counter >= 8) {
        timer.cancel();
        _diceTimer = null;
        if (!mounted) return;
        setState(() {
          _diceValue = finalValue;
          _isRolling = false;
        });
        onComplete();
      }
    });
  }

  void _handleDiceRoll() {
    if (_isRolling || _hasRolledDice) return;
    _socketService.sendDiceRoll(widget.roomCode);
    setState(() => _statusMessage = 'সার্ভার থেকে দান আসছে…');
  }

  bool _isGutiMovable(String color, int index, int diceVal) {
    int currentPos = _gutiPositions[color]![index];
    if (currentPos == 0 && diceVal == 6) return true;
    if (currentPos > 0 && currentPos + diceVal <= maxPosition) return true;
    return false;
  }

  void _onGutiTap(String color, int gutiIndex) {
    if (!_isMyTurn || !_hasRolledDice || color != myColor) return;
    if (!_isGutiMovable(color, gutiIndex, _diceValue)) return;

    int currentPos = _gutiPositions[color]![gutiIndex];
    int nextPos = currentPos == 0 ? 1 : currentPos + _diceValue;
    // সার্ভারে মুভমেন্ট পাঠানো
    _socketService.sendMove(widget.roomCode, myColor, gutiIndex, nextPos, _diceValue);
  }

  @override
  void dispose() {
    _diceTimer?.cancel();
    _socketService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text('রুম কোড: ${widget.roomCode}'),
        centerTitle: true,
        backgroundColor: Colors.deepPurple.shade700,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 15),

            // 📢 টার্ন মেসেজ ইউআই
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color:
                    _isMyTurn ? Colors.green.shade50 : Colors.blueGrey.shade50,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                    color: _isMyTurn ? Colors.green : Colors.blueGrey.shade300,
                    width: 1.5),
              ),
              child: Text(
                _statusMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _isMyTurn
                        ? Colors.green.shade900
                        : Colors.blueGrey.shade900),
              ),
            ),
            const SizedBox(height: 15),

            // 🎲 ১৫x১৫ লুডু বোর্ড গ্রিড
            Center(
              child: Container(
                width: 360,
                height: 360,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        offset: Offset(0, 5))
                  ],
                ),
                child: Column(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Row(
                        children: [
                          _buildHomeCorner(Colors.green, 'green',
                              isVisible: _selectedTotalPlayers >= 3),
                          _buildVerticalPath(isTop: true),
                          _buildHomeCorner(Colors.yellow, 'yellow',
                              isVisible: _selectedTotalPlayers == 4),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Row(
                        children: [
                          _buildHorizontalPath(isLeft: true),
                          _buildCenterHome(),
                          _buildHorizontalPath(isLeft: false),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 6,
                      child: Row(
                        children: [
                          _buildHomeCorner(Colors.blue, 'blue',
                              isVisible: true),
                          _buildVerticalPath(isTop: false),
                          _buildHomeCorner(Colors.red, 'red', isVisible: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 25),

            // 🎲 ৩ডি ডাইস বাটন
            GestureDetector(
              onTap: (_isMyTurn && !_isRolling && !_hasRolledDice)
                  ? _handleDiceRoll
                  : null,
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                        color: Colors.deepPurple.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 6))
                  ],
                ),
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  color: (_isMyTurn && !_hasRolledDice)
                      ? Colors.deepPurple.shade600
                      : Colors.grey.shade400,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 45, vertical: 15),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_getDiceIcon(_diceValue),
                            style: const TextStyle(
                                fontSize: 42, color: Colors.white)),
                        const SizedBox(width: 15),
                        Text(
                          _isRolling ? "রোল হচ্ছে..." : "পয়েন্ট: $_diceValue",
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  String _getDiceIcon(int value) {
    switch (value) {
      case 1:
        return "⚀";
      case 2:
        return "⚁";
      case 3:
        return "⚂";
      case 4:
        return "⚃";
      case 5:
        return "⚄";
      case 6:
        return "⚅";
      default:
        return "🎲";
    }
  }

  Widget _buildHomeCorner(Color color, String colorKey,
      {required bool isVisible}) {
    return Expanded(
      flex: 6,
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
            color: isVisible ? color : Colors.grey.shade300,
            border: Border.all(color: Colors.black, width: 1.5)),
        child: Center(
          child: isVisible
              ? Container(
                  width: 80,
                  height: 80,
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 6,
                            mainAxisSpacing: 6),
                    itemCount: 4,
                    itemBuilder: (context, index) {
                      if (_gutiPositions[colorKey]![index] == 0) {
                        bool triggerGlow = _isMyTurn &&
                            _hasRolledDice &&
                            colorKey == myColor &&
                            _isGutiMovable(colorKey, index, _diceValue);
                        return GestureDetector(
                          onTap: () => _onGutiTap(colorKey, index),
                          child: _build3DGuti(color, enableGlow: triggerGlow),
                        );
                      }
                      return Container();
                    },
                  ),
                )
              : Text("OFF",
                  style: TextStyle(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildCenterHome() {
    return Expanded(
      flex: 3,
      child: Container(
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.black, width: 1.5)),
        child: Center(
            child: Icon(Icons.emoji_events,
                color: Colors.amber.shade700, size: 28)),
      ),
    );
  }

  Widget _buildVerticalPath({required bool isTop}) {
    return Expanded(
      flex: 3,
      child: Container(
        decoration:
            BoxDecoration(border: Border.all(color: Colors.black, width: 1)),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3),
          itemCount: 18,
          itemBuilder: (context, index) {
            int calculatedPos = isTop ? (18 - index) : (19 + index);
            return _buildPathCell(calculatedPos);
          },
        ),
      ),
    );
  }

  Widget _buildHorizontalPath({required bool isLeft}) {
    return Expanded(
      flex: 6,
      child: Container(
        decoration:
            BoxDecoration(border: Border.all(color: Colors.black, width: 1)),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6),
          itemCount: 18,
          itemBuilder: (context, index) {
            int calculatedPos = isLeft ? (index + 1) : (37 + index);
            return _buildPathCell(calculatedPos);
          },
        ),
      ),
    );
  }

  Widget _buildPathCell(int cellPosition) {
    List<Widget> gutiWidgets = [];
    _gutiPositions.forEach((colorKey, positions) {
      if (colorKey == 'green' && _selectedTotalPlayers < 3) return;
      if (colorKey == 'yellow' && _selectedTotalPlayers < 4) return;

      Color actualColor = colorKey == 'blue'
          ? Colors.blue
          : (colorKey == 'red'
              ? Colors.red
              : (colorKey == 'green' ? Colors.green : Colors.yellow));

      for (int i = 0; i < 4; i++) {
        if (positions[i] == cellPosition) {
          bool triggerGlow = _isMyTurn &&
              _hasRolledDice &&
              colorKey == myColor &&
              _isGutiMovable(colorKey, i, _diceValue);
          gutiWidgets.add(
            GestureDetector(
              onTap: () => _onGutiTap(colorKey, i),
              child: Padding(
                padding: const EdgeInsets.all(1),
                child: _build3DGuti(actualColor,
                    size: 14, enableGlow: triggerGlow),
              ),
            ),
          );
        }
      }
    });

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black.withOpacity(0.12), width: 0.5),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: gutiWidgets,
      ),
    );
  }

  Widget _build3DGuti(Color color,
      {double size = 24, bool enableGlow = false}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Colors.white.withOpacity(0.95),
            color,
            color.withOpacity(0.75)
          ],
          center: const Alignment(-0.3, -0.3),
          radius: 0.75,
        ),
        boxShadow: [
          if (enableGlow)
            BoxShadow(
              color: Colors.greenAccent.shade400,
              blurRadius: 10,
              spreadRadius: 3,
            )
          else
            const BoxShadow(
              color: Colors.black38,
              blurRadius: 3,
              offset: Offset(1, 2),
            ),
        ],
      ),
      child: Center(
        child: Container(
          width: size * 0.35,
          height: size * 0.35,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withOpacity(0.15),
          ),
        ),
      ),
    );
  }
}
