import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../services/socket_service.dart';

class LudoScreen extends StatefulWidget {
  final String userId;
  final String roomCode;
  final int totalPlayers;
  final List<String> allPlayers;
  final bool isComputerMode;

  const LudoScreen({
    super.key,
    required this.userId,
    required this.roomCode,
    required this.totalPlayers,
    required this.allPlayers,
    this.isComputerMode = false,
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
  bool _isAwaitingDiceResult = false;
  Timer? _diceResponseTimer;
  String _statusMessage = "গেম শুরু হয়েছে!";
  Timer? _diceTimer;
  Timer? _aiTimer;
  int _currentTurnIndex = 0;
  bool _gameFinished = false;

  @override
  void initState() {
    super.initState();

    _selectedTotalPlayers = widget.totalPlayers;
    colorsList = ['blue', 'red', 'green', 'yellow'];

    // অল প্লেয়ার লিস্টে নিজের পজিশন অনুযায়ী কালার নির্ধারণ
    int myIndex = widget.allPlayers.indexOf(widget.userId);
    myColor = colorsList[myIndex == -1 ? 0 : myIndex];

    if (widget.isComputerMode) {
      _isMyTurn = true;
      _statusMessage = 'আপনার চাল! দান চালুন। 🎲';
    } else {
      _listenGameEvents();
    }
  }

  String get _activeLocalPlayer =>
      widget.allPlayers[_currentTurnIndex.clamp(0, widget.allPlayers.length - 1)];

  bool _hasAnyMove(String color, int dice) =>
      List.generate(4, (i) => i).any((i) => _isGutiMovable(color, i, dice));

  void _rollLocalDice() {
    if (_gameFinished || !_isMyTurn || _isRolling || _hasRolledDice) return;
    final value = Random().nextInt(6) + 1;
    _animateDice(value, () {
      if (!mounted) return;
      setState(() {
        _hasRolledDice = true;
        _statusMessage = _hasAnyMove(myColor, value)
            ? (value == 6 ? 'ছক্কা! একটি ঘুঁটি বেছে নিন। ✨' : 'হাইলাইট করা ঘুঁটি বেছে নিন।')
            : 'এই দানে কোনো ঘুঁটি চালানো যাবে না।';
      });
      if (!_hasAnyMove(myColor, value)) {
        _aiTimer = Timer(const Duration(milliseconds: 700), _advanceLocalTurn);
      }
    });
  }

  void _advanceLocalTurn() {
    if (!mounted || _gameFinished) return;
    setState(() {
      _currentTurnIndex = (_currentTurnIndex + 1) % widget.allPlayers.length;
      _isMyTurn = _currentTurnIndex == 0;
      _hasRolledDice = false;
      _isRolling = false;
      _statusMessage = _isMyTurn
          ? 'আপনার চাল! দান চালুন। 🎲'
          : '${_activeLocalPlayer} দান চালছে…';
    });
    if (!_isMyTurn) _scheduleComputerTurn();
  }

  void _scheduleComputerTurn() {
    _aiTimer?.cancel();
    _aiTimer = Timer(const Duration(milliseconds: 850), _playComputerTurn);
  }

  void _playComputerTurn() {
    if (!mounted || !widget.isComputerMode || _isMyTurn || _gameFinished) return;
    final color = colorsList[_currentTurnIndex];
    final value = Random().nextInt(6) + 1;
    _animateDice(value, () {
      if (!mounted) return;
      setState(() {
        _hasRolledDice = true;
        _statusMessage = '${_activeLocalPlayer} দান পেয়েছে: $value';
      });
      final candidates = <int>[
        for (var i = 0; i < 4; i++)
          if (_isGutiMovable(color, i, value)) i,
      ];
      if (candidates.isEmpty) {
        _aiTimer = Timer(const Duration(milliseconds: 650), _advanceLocalTurn);
        return;
      }

      int scoreMove(int index) {
        final oldPos = _gutiPositions[color]![index];
        final nextPos = oldPos == 0 ? 1 : oldPos + value;
        var score = nextPos * 2;
        if (oldPos == 0 && value == 6) score += 35;
        if (![1, 9, 14, 22, 27, 35, 40, 48].contains(nextPos)) {
          for (final entry in _gutiPositions.entries) {
            if (entry.key != color && entry.value.contains(nextPos)) score += 45;
          }
        }
        if (nextPos == maxPosition) score += 100;
        return score;
      }

      candidates.sort((a, b) => scoreMove(b).compareTo(scoreMove(a)));
      _aiTimer = Timer(const Duration(milliseconds: 700), () {
        if (mounted) _completeLocalMove(color, candidates.first, value);
      });
    });
  }

  void _completeLocalMove(String color, int index, int diceValue) {
    if (!mounted || _gameFinished) return;
    final oldPos = _gutiPositions[color]![index];
    final nextPos = oldPos == 0 ? 1 : oldPos + diceValue;
    setState(() {
      _gutiPositions[color]![index] = nextPos;
      _statusMessage = '${color.toUpperCase()} ঘুঁটি চালেছে।';
    });
    _checkGutiCut(color, nextPos);

    if (_gutiPositions[color]!.every((position) => position == maxPosition)) {
      setState(() {
        _gameFinished = true;
        _statusMessage = color == myColor
            ? 'অভিনন্দন! আপনি গেম জিতেছেন! 🏆'
            : '${_activeLocalPlayer} গেম জিতেছে!';
      });
      return;
    }
    if (diceValue == 6) {
      setState(() {
        _hasRolledDice = false;
        _isMyTurn = _currentTurnIndex == 0;
        _statusMessage = _isMyTurn ? 'ছক্কা! আবার আপনার চাল।' : '${_activeLocalPlayer} আবার খেলছে…';
      });
      if (!_isMyTurn) _scheduleComputerTurn();
    } else {
      _advanceLocalTurn();
    }
  }

  void _listenGameEvents() {
    _socketService.connectToServer(
      userId: widget.userId,
      onRoomUpdated: (roomCode, players, totalPlayers) {},
      onTurnUpdate: (isMyTurn, activePlayer) {
        _diceTimer?.cancel();
        _diceTimer = null;
        _diceResponseTimer?.cancel();
        _diceResponseTimer = null;
        _isAwaitingDiceResult = false;
        setState(() {
          _isRolling = false;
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
        if (_isAwaitingDiceResult) {
          _diceTimer?.cancel();
          _diceTimer = null;
          _diceResponseTimer?.cancel();
          _diceResponseTimer = null;
          _isAwaitingDiceResult = false;
        }
        if (!mounted) return;
        setState(() {
          _isRolling = false;
          _statusMessage = status;
        });
      },
      onDiceRolled: (playerId, diceValue) {
        _diceResponseTimer?.cancel();
        _diceResponseTimer = null;
        _isAwaitingDiceResult = false;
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
    if (!_isMyTurn || _isRolling || _hasRolledDice || _isAwaitingDiceResult) return;
    if (widget.isComputerMode) {
      _rollLocalDice();
      return;
    }

    setState(() {
      _isAwaitingDiceResult = true;
      _isRolling = true;
      _statusMessage = 'দান ঘুরছে… সার্ভারের ফলাফলের অপেক্ষা করুন।';
    });

    // Show an immediate rolling animation while the server decides the result.
    _diceTimer?.cancel();
    _diceTimer = Timer.periodic(const Duration(milliseconds: 85), (timer) {
      if (!mounted || !_isAwaitingDiceResult) {
        timer.cancel();
        return;
      }
      setState(() => _diceValue = Random().nextInt(6) + 1);
    });

    // Never leave the dice stuck in a loading state if the server does not reply.
    _diceResponseTimer?.cancel();
    _diceResponseTimer = Timer(const Duration(seconds: 12), () {
      if (!mounted || !_isAwaitingDiceResult) return;
      _diceTimer?.cancel();
      _diceTimer = null;
      setState(() {
        _isAwaitingDiceResult = false;
        _isRolling = false;
        _statusMessage = 'সার্ভার থেকে দান পাওয়া যায়নি। সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।';
      });
    });

    _socketService.sendDiceRoll(widget.roomCode);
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

    if (widget.isComputerMode) {
      _completeLocalMove(color, gutiIndex, _diceValue);
      return;
    }
    int currentPos = _gutiPositions[color]![gutiIndex];
    int nextPos = currentPos == 0 ? 1 : currentPos + _diceValue;
    _socketService.sendMove(widget.roomCode, myColor, gutiIndex, nextPos, _diceValue);
  }

  @override
  void dispose() {
    _diceTimer?.cancel();
    _diceResponseTimer?.cancel();
    _aiTimer?.cancel();
    if (!widget.isComputerMode) _socketService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1022),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('ULM LUDO', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.8)),
            Text(widget.isComputerMode ? 'COMPUTER MATCH' : 'ROOM  ${widget.roomCode}', style: const TextStyle(fontSize: 10, color: Color(0xFFD2C9FF), letterSpacing: 1.5)),
          ],
        ),
        centerTitle: false,
        backgroundColor: const Color(0xFF17183B),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14, top: 10, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF29264F),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF6455A7)),
            ),
            child: Row(children: [
              const Icon(Icons.people_alt_rounded, color: Color(0xFFFFD77A), size: 15),
              const SizedBox(width: 6),
              Text(widget.isComputerMode ? '${widget.allPlayers.length} PLAYERS' : '${widget.allPlayers.length}/${widget.totalPlayers}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ]),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF17183B), Color(0xFF0B1022), Color(0xFF15112C)],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final boardSize = (constraints.maxWidth - 28).clamp(280.0, 470.0).toDouble();
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _isMyTurn
                              ? const [Color(0xFF1C694F), Color(0xFF153D43)]
                              : const [Color(0xFF292B55), Color(0xFF20223F)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _isMyTurn ? const Color(0xFF62E6B1) : const Color(0xFF555783),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (_isMyTurn ? const Color(0xFF39D6A0) : Colors.black).withOpacity(.18),
                              blurRadius: 18, offset: const Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Row(children: [
                          Icon(_isMyTurn ? Icons.sports_esports_rounded : Icons.hourglass_top_rounded,
                            color: _isMyTurn ? const Color(0xFF8CFFD0) : const Color(0xFFFFD77A), size: 22),
                          const SizedBox(width: 11),
                          Expanded(child: Text(_statusMessage,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700))),
                        ]),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(23),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFFE7A0), Color(0xFFB77B36), Color(0xFF68442D)],
                          ),
                          border: Border.all(color: const Color(0xFFFFE8B4), width: 1.2),
                          boxShadow: const [
                            BoxShadow(color: Color(0x99000000), blurRadius: 28, offset: Offset(0, 16)),
                            BoxShadow(color: Color(0xFF543725), blurRadius: 0, offset: Offset(0, 7)),
                          ],
                        ),
                        child: Container(
                          width: boardSize,
                          height: boardSize,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8F7F1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF5A452E), width: 1.4),
                            boxShadow: const [
                              BoxShadow(color: Color(0x55000000), blurRadius: 10, offset: Offset(0, 4)),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              Expanded(
                                flex: 6,
                                child: Row(children: [
                                  _buildHomeCorner(Colors.green, 'green', isVisible: _selectedTotalPlayers >= 3),
                                  _buildVerticalPath(isTop: true),
                                  _buildHomeCorner(Colors.yellow, 'yellow', isVisible: _selectedTotalPlayers == 4),
                                ]),
                              ),
                              Expanded(
                                flex: 3,
                                child: Row(children: [
                                  _buildHorizontalPath(isLeft: true),
                                  _buildCenterHome(),
                                  _buildHorizontalPath(isLeft: false),
                                ]),
                              ),
                              Expanded(
                                flex: 6,
                                child: Row(children: [
                                  _buildHomeCorner(Colors.blue, 'blue', isVisible: true),
                                  _buildVerticalPath(isTop: false),
                                  _buildHomeCorner(Colors.red, 'red', isVisible: true),
                                ]),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      GestureDetector(
                        onTap: (_isMyTurn && !_isRolling && !_hasRolledDice) ? _handleDiceRoll : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.fromLTRB(23, 13, 27, 17),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: (_isMyTurn && !_hasRolledDice)
                                ? const [Color(0xFFB6A3FF), Color(0xFF7959E8), Color(0xFF4930A4)]
                                : const [Color(0xFF55566F), Color(0xFF35364E)],
                            ),
                            border: Border.all(color: const Color(0xFFC9BBFF).withOpacity(.5)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF070916).withOpacity(.7),
                                blurRadius: 0, offset: const Offset(0, 7),
                              ),
                              BoxShadow(
                                color: const Color(0xFF8B70F5).withOpacity(.28),
                                blurRadius: 22, offset: const Offset(0, 9),
                              ),
                            ],
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Container(
                              width: 66, height: 66,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(17),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Colors.white, Color(0xFFE2DFFF), Color(0xFFB7ACF3)],
                                ),
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: const [
                                  BoxShadow(color: Color(0xFF45358D), blurRadius: 0, offset: Offset(0, 5)),
                                  BoxShadow(color: Color(0x557B66E8), blurRadius: 12, offset: Offset(0, 4)),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(_getDiceIcon(_diceValue),
                                style: const TextStyle(fontSize: 43, color: Color(0xFF33265E), shadows: [
                                  Shadow(color: Color(0x557A6DAA), blurRadius: 3, offset: Offset(1, 2)),
                                ])),
                            ),
                            const SizedBox(width: 16),
                            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_isRolling ? 'ROLLING…' : 'DICE ROLL',
                                style: const TextStyle(color: Color(0xFFE5DEFF), fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 4),
                              Text(_isRolling ? 'দান ঘুরছে' : 'পয়েন্ট: $_diceValue',
                                style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 2),
                              Text(_isAwaitingDiceResult ? 'সার্ভারের ফলাফল আসছে…' : (_isMyTurn && !_hasRolledDice ? 'ট্যাপ করে দান চালুন' : 'আপনার চালের অপেক্ষা'),
                                style: const TextStyle(color: Color(0xFFD5CCFF), fontSize: 10)),
                            ]),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text('ULM LUDO  •  ONLINE MATCH',
                        style: TextStyle(color: Colors.white.withOpacity(.35), fontSize: 10,
                          letterSpacing: 1.8, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            );
          },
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
