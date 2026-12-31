import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/socket_service.dart';
import '../services/guest_data_service.dart';

class LudoScreen extends StatefulWidget {
  final String userId;
  final String roomCode;
  final int totalPlayers;
  final List<String> allPlayers;
  final bool isComputerMode;
  final bool isLocalMultiplayer;
  final String preferredColor;
  final String boardTheme;
  final List<String>? playerColors;
  final Map<String, dynamic>? resumeData;

  const LudoScreen({
    super.key,
    required this.userId,
    required this.roomCode,
    required this.totalPlayers,
    required this.allPlayers,
    this.isComputerMode = false,
    this.isLocalMultiplayer = false,
    this.preferredColor = 'blue',
    this.boardTheme = 'royal',
    this.playerColors,
    this.resumeData,
  });

  @override
  State<LudoScreen> createState() => _LudoScreenState();
}

class _LudoScreenState extends State<LudoScreen> {
  final SocketService _socketService = SocketService();
  final AudioPlayer _diceAudioPlayer = AudioPlayer();
  final AudioPlayer _moveAudioPlayer = AudioPlayer();
  final AudioPlayer _eventAudioPlayer = AudioPlayer();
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
  String? _rollingDiceColor;
  final Map<String, int> _diceValuesByColor = {
    'green': 1, 'yellow': 1, 'blue': 1, 'red': 1,
  };
  final Map<String, String> _playerColorById = {};
  double _diceRollProgress = 0;
  bool _hasVisibleDiceResult = false;
  bool _hasRolledDice = false;
  bool _isAwaitingDiceResult = false;
  Timer? _diceResponseTimer;
  String _statusMessage = "গেম শুরু হয়েছে!";
  Timer? _diceTimer;
  Timer? _aiTimer;
  int _currentTurnIndex = 0;
  bool _gameFinished = false;
  final List<String> _winnerColors = <String>[];
  bool _soundEnabled = true;
  bool _isSubmittingMove = false;
  String? _pendingMoveColor;
  int? _pendingMoveIndex;
  Timer? _moveResponseTimer;
  Timer? _snapshotReconcileTimer;
  bool _hasReceivedInitialOnlineSnapshot = false;
  final Set<String> _animatingTokens = <String>{};
  String? _celebratingTokenKey;
  final Map<String, Offset> _visualTokenCells = <String, Offset>{};
  // Preserve each pawn's visual slot on a square when another pawn leaves it.
  final Map<String, Offset> _stableCellTokenOffsets = <String, Offset>{};
  // Serialize every online pawn animation globally. Only one pawn may animate
  // at a time, even when socket events for different pawns arrive together.
  Future<void> _onlineMoveQueue = Future<void>.value();
  int _onlineQueuedMoveCount = 0;
  // Hold the complete latest server position set while any pawn is animating;
  // applying a partial snapshot mid-animation makes unrelated pawns jump.
  final Map<String, int> _pendingSnapshotPositions = <String, int>{};
  // Latest authoritative playerMoved destination for each pawn currently
  // being animated; snapshots cannot overwrite these destinations mid-flight.
  final Map<String, int> _queuedOnlineMoveTargets = <String, int>{};
  Timer? _yardAnimationTimer;
  double _yardAnimationPhase = 0;
  Map<String, dynamic> _customization = <String, dynamic>{};
  // Per-player streak: the third consecutive six forfeits the current turn.
  final Map<int, int> _consecutiveSixesByTurn = {};

  @override
  void initState() {
    super.initState();
    unawaited(_loadSoundPreference());
    unawaited(_loadCustomization());
    // Keep the match immersive; responsive layout uses the full available viewport.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _yardAnimationTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted) return;
      setState(() => _yardAnimationPhase = (_yardAnimationPhase + .055) % (2 * pi));
    });

    _selectedTotalPlayers = widget.totalPlayers;
    const oppositeCorner = {
      'blue': 'yellow',
      'yellow': 'blue',
      'green': 'red',
      'red': 'green',
    };
    // In a two-player computer match, enforce the opposite board corner here
    // as well, rather than relying only on the home-screen seat preview.
    // Board mapping: blue=bottom-left, yellow=top-right,
    // green=top-left, red=bottom-right.
    // Only render seats that are actually participating. The home screen
    // supplies a four-color preview list even when the match has only 2 players;
    // using it untrimmed made unused players' tokens appear on the board.
    // Seat numbering follows the board clockwise:
    // bottom-left (blue) -> bottom-right (red) -> top-right (yellow) -> top-left (green).
    const clockwiseSeats = ['blue', 'red', 'yellow', 'green'];
    final activeSeatCount = widget.isComputerMode
        ? _selectedTotalPlayers.clamp(2, 4).toInt()
        : widget.allPlayers.length.clamp(1, 4).toInt();

    if (activeSeatCount == 2) {
      // Two-player games always use opposite corners:
      // P1 (blue) faces P3 (yellow), and P2 (red) faces P4 (green).
      // The chosen human seat stays first in the turn list; the opponent
      // occupies its opposite corner, never the adjacent P2/P3 seat.
      final humanSeat = clockwiseSeats.contains(widget.preferredColor)
          ? widget.preferredColor
          : 'blue';
      colorsList = [
        humanSeat,
        oppositeCorner[humanSeat]!,
      ];
    } else {
      // Four-player matches always rotate in board-number order:
      // P1 blue -> P2 red -> P3 yellow -> P4 green.
      colorsList = clockwiseSeats;
    }

    // অল প্লেয়ার লিস্টে নিজের পজিশন অনুযায়ী কালার নির্ধারণ
    int myIndex = widget.allPlayers.indexOf(widget.userId);
    myColor = colorsList[myIndex == -1 ? 0 : myIndex];

    if (widget.isComputerMode || widget.isLocalMultiplayer) {
      _isMyTurn = true;
      myColor = colorsList[0];
      _statusMessage = widget.isLocalMultiplayer
          ? '${_activeLocalPlayer} এর চাল! দান চালুন। 🎲'
          : 'আপনার চাল! দান চালুন। 🎲';
    } else {
      _listenGameEvents();
    }
    if (widget.resumeData != null) {
      _restoreSavedGame(widget.resumeData!);
      if (widget.isComputerMode && !_isMyTurn) _scheduleComputerTurn();
    }
  }

  Future<void> _loadCustomization() async {
    final value = await GuestDataService.loadCustomization();
    if (mounted) setState(() => _customization = value);
  }

  int _customIndex(int category) => (_customization['c$category'] as int?) ?? 0;
  Color _customBoardColor(int index) {
    const palettes = <List<Color>>[
      [Color(0xFF5B3A25), Color(0xFFD5A66B), Color(0xFF70452D)],
      [Color(0xFF64748B), Color(0xFFE2E8F0), Color(0xFF334155)],
      [Color(0xFF7C3AED), Color(0xFFC4B5FD), Color(0xFF4C1D95)],
      [Color(0xFF0F766E), Color(0xFF99F6E4), Color(0xFF134E4A)],
      [Color(0xFF0E7490), Color(0xFFA5F3FC), Color(0xFF164E63)],
      [Color(0xFF854D0E), Color(0xFFFDE68A), Color(0xFF713F12)],
      [Color(0xFF166534), Color(0xFFBBF7D0), Color(0xFF14532D)],
      [Color(0xFF9D174D), Color(0xFFFBCFE8), Color(0xFF831843)],
      [Color(0xFF1D4ED8), Color(0xFFBFDBFE), Color(0xFF1E3A8A)],
      [Color(0xFF4338CA), Color(0xFFC7D2FE), Color(0xFF312E81)],
      [Color(0xFF475569), Color(0xFFE2E8F0), Color(0xFF1E293B)],
      [Color(0xFF6B21A8), Color(0xFFE9D5FF), Color(0xFF581C87)],
      [Color(0xFF0F766E), Color(0xFFCCFBF1), Color(0xFF115E59)],
      [Color(0xFFB45309), Color(0xFFFFEDD5), Color(0xFF7C2D12)],
      [Color(0xFF78716C), Color(0xFFE7E5E4), Color(0xFF44403C)],
      [Color(0xFF0369A1), Color(0xFFBAE6FD), Color(0xFF0C4A6E)],
      [Color(0xFF6D28D9), Color(0xFFEDE9FE), Color(0xFF4C1D95)],
      [Color(0xFF15803D), Color(0xFFDCFCE7), Color(0xFF14532D)],
      [Color(0xFFBE185D), Color(0xFFFCE7F3), Color(0xFF831843)],
      [Color(0xFF1E40AF), Color(0xFFDBEAFE), Color(0xFF172554)],
    ];
    return palettes[index % palettes.length][1];
  }
  Color _customMotionTint(int index) {
    final hue = (index * 36.0 + _yardAnimationPhase * 18) % 360;
    return HSLColor.fromAHSL(1, hue, .42, .78).toColor();
  }
  List<Color> _customMotionPalette(int index) {
    const scenes = <List<Color>>[
      [Color(0xFF152A54), Color(0xFF6551A4), Color(0xFF159E9A)],
      [Color(0xFF3A1D54), Color(0xFFB24C79), Color(0xFFFFB66B)],
      [Color(0xFF123B35), Color(0xFF29866C), Color(0xFFA4D68B)],
      [Color(0xFF18304A), Color(0xFF397DA5), Color(0xFF8CD7E8)],
      [Color(0xFF422B22), Color(0xFF9A633D), Color(0xFFE4B77C)],
      [Color(0xFF24304A), Color(0xFF7885A5), Color(0xFFC4D2E8)],
      [Color(0xFF401E36), Color(0xFF9B416D), Color(0xFFE3A2BD)],
      [Color(0xFF203A24), Color(0xFF4F8751), Color(0xFFC1D98A)],
      [Color(0xFF3A2B16), Color(0xFFAA7A2C), Color(0xFFEFD48A)],
      [Color(0xFF18213B), Color(0xFF374F83), Color(0xFF9C83D5)],
    ];
    final colors = scenes[index % scenes.length];
    final shift = .5 + .5 * sin(_yardAnimationPhase);
    return [Color.lerp(colors[0], colors[1], shift * .28)!, colors[1], Color.lerp(colors[2], colors[0], shift * .22)!];
  }
  static const List<IconData> _customTrackIcons = [
    Icons.local_florist_rounded, Icons.star_rounded, Icons.diamond_rounded,
    Icons.auto_awesome_rounded, Icons.brightness_5_rounded, Icons.favorite_rounded,
    Icons.bolt_rounded, Icons.spa_rounded, Icons.eco_rounded, Icons.catching_pokemon,
    Icons.workspace_premium_rounded, Icons.hexagon_rounded, Icons.pets_rounded,
    Icons.park_rounded, Icons.snowing, Icons.wb_twilight_rounded,
    Icons.rocket_launch_rounded, Icons.shield_rounded, Icons.sports_esports_rounded,
    Icons.public_rounded,
  ];
  static const List<IconData> _customDecorationIcons = [
    Icons.park, Icons.diamond, Icons.workspace_premium, Icons.stars, Icons.auto_awesome,
    Icons.cloud, Icons.waves, Icons.grid_on, Icons.local_florist, Icons.pets,
    Icons.hexagon, Icons.account_balance, Icons.ac_unit, Icons.blur_circular, Icons.circle,
    Icons.settings, Icons.texture, Icons.pets, Icons.explore, Icons.shield,
  ];
  IconData _customIcon(int category) => _customTrackIcons[_customIndex(category) % _customTrackIcons.length];

  Future<void> _loadSoundPreference() async {
    final enabled = await GuestDataService.loadSoundEnabled();
    if (mounted) setState(() => _soundEnabled = enabled);
  }

  Future<void> _toggleSound() async {
    final next = !_soundEnabled;
    setState(() => _soundEnabled = next);
    await GuestDataService.saveSoundEnabled(next);
  }

  void _restoreSavedGame(Map<String, dynamic> data) {
    try {
      final positions = data['positions'];
      if (positions is Map) {
        for (final color in ['green', 'yellow', 'blue', 'red']) {
          final values = positions[color];
          if (values is List && values.length == 4) {
            _gutiPositions[color] = values.map((value) => (value as num).toInt()).toList();
          }
        }
      }
      _currentTurnIndex = ((data['turnIndex'] as num?)?.toInt() ?? 0)
          .clamp(0, widget.allPlayers.length - 1);
      _diceValue = (data['diceValue'] as num?)?.toInt() ?? 1;
      _hasRolledDice = data['hasRolledDice'] == true;
      _hasVisibleDiceResult = _hasRolledDice;
      _gameFinished = data['gameFinished'] == true;
      final savedWinners = data['winnerColors'];
      if (savedWinners is List) {
        _winnerColors
          ..clear()
          ..addAll(savedWinners.map((value) => value.toString()).where(colorsList.contains));
      }
      final streaks = data['sixStreaks'];
      if (streaks is Map) {
        for (final entry in streaks.entries) {
          final index = int.tryParse(entry.key.toString());
          if (index != null && entry.value is num) _consecutiveSixesByTurn[index] = (entry.value as num).toInt();
        }
      }
      _isMyTurn = widget.isLocalMultiplayer || _currentTurnIndex == 0;
      myColor = _activeTurnColor;
      _diceValuesByColor[myColor] = _diceValue;
      _statusMessage = 'আগের গেমটি পুনরায় চালু হয়েছে।';
    } catch (_) {
      _statusMessage = 'সেভ করা গেমটি পুরোপুরি পুনরুদ্ধার করা যায়নি।';
    }
  }

  Future<void> _saveLocalGame() async {
    if (!widget.isComputerMode && !widget.isLocalMultiplayer) return;
    await GuestDataService.saveGame({
      'userId': widget.userId,
      'roomCode': widget.roomCode,
      'totalPlayers': widget.totalPlayers,
      'allPlayers': widget.allPlayers,
      'isComputerMode': widget.isComputerMode,
      'isLocalMultiplayer': widget.isLocalMultiplayer,
      'preferredColor': widget.preferredColor,
      'boardTheme': widget.boardTheme,
      'playerColors': colorsList,
      'positions': _gutiPositions,
      'turnIndex': _currentTurnIndex,
      'diceValue': _diceValue,
      'hasRolledDice': _hasRolledDice,
      'gameFinished': _gameFinished,
      'winnerColors': _winnerColors,
      'sixStreaks': _consecutiveSixesByTurn.map((key, value) => MapEntry(key.toString(), value)),
      'savedAt': DateTime.now().toIso8601String(),
    });
  }

  String get _activeLocalPlayer =>
      widget.allPlayers[_currentTurnIndex % widget.allPlayers.length];

  String get _activeTurnColor =>
      colorsList[_currentTurnIndex % colorsList.length];

  int _playerIndexForColor(String color) => colorsList.indexOf(color);

  int _playerNumberForColor(String color) {
    const clockwiseSeats = ['blue', 'red', 'yellow', 'green'];
    final seatIndex = clockwiseSeats.indexOf(color);
    return seatIndex < 0 ? 1 : seatIndex + 1;
  }

  String _winnerMessageForColor(String color) {
    final playerIndex = _playerIndexForColor(color);
    final playerNumber = _playerNumberForColor(color);
    final playerName = playerIndex >= 0 && playerIndex < widget.allPlayers.length
        ? widget.allPlayers[playerIndex]
        : 'প্লেয়ার $playerNumber';
    if (widget.isComputerMode && playerIndex == 0) {
      return '🏆 অভিনন্দন! আপনি জিতেছেন!';
    }
    return '🏆 প্লেয়ার $playerNumber ($playerName) জিতেছে!';
  }

  bool _hasAnyMove(String color, int dice) =>
      List.generate(4, (i) => i).any((i) => _isGutiMovable(color, i, dice));

  void _rollLocalDice() {
    if (_gameFinished || !_isMyTurn || _isRolling || _hasRolledDice) return;
    final value = Random().nextInt(6) + 1;
    final sixStreak = _consecutiveSixesByTurn[_currentTurnIndex] ?? 0;
    if (value == 6 && sixStreak >= 2) {
      _consecutiveSixesByTurn[_currentTurnIndex] = 0;
      _animateDice(_activeTurnColor, value, () {
        if (!mounted) return;
        setState(() => _statusMessage = 'পরপর তিনবার ছক্কা! এই পালাটি বাতিল।');
        _aiTimer = Timer(const Duration(milliseconds: 700), _advanceLocalTurn);
      });
      return;
    }
    _consecutiveSixesByTurn[_currentTurnIndex] = value == 6 ? sixStreak + 1 : 0;
    _animateDice(_activeTurnColor, value, () {
      if (!mounted) return;
      setState(() {
        _hasRolledDice = true;
        _statusMessage = _hasAnyMove(myColor, value)
            ? (value == 6 ? 'ছক্কা! একটি ঘুঁটি বেছে নিন। ✨' : 'হাইলাইট করা ঘুঁটি বেছে নিন।')
            : 'এই দানে কোনো ঘুঁটি চালানো যাবে না।';
      });
      // Persist the rolled result too, so resuming does not reroll the turn.
      unawaited(_saveLocalGame());
      if (!_hasAnyMove(myColor, value)) {
        if (value == 6) {
          setState(() {
            _hasRolledDice = false;
            _statusMessage = 'ছক্কা উঠেছে! চাল না থাকলেও আবার দান পাবেন।';
          });
        } else {
          _aiTimer = Timer(const Duration(milliseconds: 700), _advanceLocalTurn);
        }
      }
    });
  }

  void _advanceLocalTurn() {
    if (!mounted || _gameFinished) return;
    setState(() {
      var attempts = 0;
      do {
        _currentTurnIndex = (_currentTurnIndex + 1) % colorsList.length;
        attempts++;
      } while (_winnerColors.contains(_activeTurnColor) && attempts < colorsList.length);
      _isMyTurn = widget.isLocalMultiplayer || _currentTurnIndex == 0;
      myColor = _activeTurnColor;
      _hasRolledDice = false;
      _isRolling = false;
      _rollingDiceColor = null;
      _hasVisibleDiceResult = false;
      _statusMessage = widget.isLocalMultiplayer
          ? '${_activeLocalPlayer} এর চাল! দান চালুন। 🎲'
          : (_isMyTurn ? 'আপনার চাল! দান চালুন। 🎲' : '${_activeLocalPlayer} দান চালছে…');
    });
    unawaited(_saveLocalGame());
    if (widget.isComputerMode && !_isMyTurn) _scheduleComputerTurn();
  }

  void _scheduleComputerTurn() {
    _aiTimer?.cancel();
    _aiTimer = Timer(const Duration(milliseconds: 850), _playComputerTurn);
  }

  void _playComputerTurn() {
    if (!mounted || !widget.isComputerMode || _isMyTurn || _gameFinished) return;
    final color = colorsList[_currentTurnIndex];
    final value = Random().nextInt(6) + 1;
    final sixStreak = _consecutiveSixesByTurn[_currentTurnIndex] ?? 0;
    if (value == 6 && sixStreak >= 2) {
      _consecutiveSixesByTurn[_currentTurnIndex] = 0;
      _animateDice(color, value, () {
        if (!mounted) return;
        setState(() => _statusMessage = 'পরপর তিনবার ছক্কা! কম্পিউটারের পালা বাতিল।');
        _aiTimer = Timer(const Duration(milliseconds: 650), _advanceLocalTurn);
      });
      return;
    }
    _consecutiveSixesByTurn[_currentTurnIndex] = value == 6 ? sixStreak + 1 : 0;
    _animateDice(color, value, () {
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
        if (value == 6) {
          setState(() {
            _hasRolledDice = false;
            _statusMessage = '${_activeLocalPlayer} ছক্কা পেয়েছে, আবার দান পাচ্ছে…';
          });
          _scheduleComputerTurn();
        } else {
          _aiTimer = Timer(const Duration(milliseconds: 650), _advanceLocalTurn);
        }
        return;
      }

      int scoreMove(int index) {
        final oldPos = _gutiPositions[color]![index];
        final nextPos = oldPos == 0 ? 1 : oldPos + value;
        var score = nextPos * 2;
        if (oldPos == 0 && value == 6) score += 35;
        if (nextPos >= 1 && nextPos <= 51) {
          final targetTrack = (_startOffsets[color]! + nextPos - 1) % 52;
          const safeZones = [0, 8, 13, 21, 26, 34, 39, 47];
          if (!safeZones.contains(targetTrack)) {
            for (final entry in _gutiPositions.entries) {
              if (entry.key == color) continue;
              for (final enemyProgress in entry.value) {
                if (enemyProgress < 1 || enemyProgress > 51) continue;
                final enemyTrack = (_startOffsets[entry.key]! + enemyProgress - 1) % 52;
                if (enemyTrack == targetTrack) score += 60;
              }
            }
          }
        }
        if (nextPos >= 52) score += 12;
        if (nextPos == maxPosition) score += 100;
        return score;
      }

      candidates.sort((a, b) => scoreMove(b).compareTo(scoreMove(a)));
      _aiTimer = Timer(const Duration(milliseconds: 700), () {
        if (mounted) _completeLocalMove(color, candidates.first, value);
      });
    });
  }

  Future<void> _completeLocalMove(String color, int index, int diceValue) async {
    if (!mounted || _gameFinished) return;
    final oldPos = _gutiPositions[color]![index];
    final nextPos = oldPos == 0 ? 1 : oldPos + diceValue;
    // Move one square at a time. Diagonal joins get an orthogonal waypoint
    // so the pawn follows the Ludo track instead of cutting across corners.
    for (var step = oldPos == 0 ? 1 : oldPos + 1; step <= nextPos; step++) {
      if (!mounted || _gameFinished) return;
      await _animateTokenStep(color, index, step == 1 && oldPos == 0 ? 0 : step - 1, step);
      if (!mounted || _gameFinished) return;
      setState(() {
        _statusMessage = '${color.toUpperCase()} ঘুঁটি ${step - (oldPos == 0 ? 0 : oldPos)} / $diceValue ঘর এগোচ্ছে…';
      });
      unawaited(_saveLocalGame());
    }
    if (!mounted) return;
    final wasCaptured = await _checkGutiCut(color, nextPos);
    if (wasCaptured) {
      setState(() {});
      unawaited(_playEventSound('audio/capture.wav'));
    }
    HapticFeedback.lightImpact();
    if (wasCaptured) HapticFeedback.mediumImpact();

    final reachedHome = nextPos == maxPosition;
    if (reachedHome) await _celebrateTokenHome(color, index);
    if (_gutiPositions[color]!.every((position) => position == maxPosition)) {
      if (!_winnerColors.contains(color)) _winnerColors.add(color);
      final requiredPlacements = max(1, colorsList.length - 1);
      if (_winnerColors.length >= requiredPlacements) {
        setState(() {
          _gameFinished = true;
          _statusMessage = _winnerColors.asMap().entries
              .map((entry) => '${entry.key == 0 ? '🥇 প্রথম' : entry.key == 1 ? '🥈 দ্বিতীয়' : '🥉 তৃতীয়'}: ${_winnerMessageForColor(entry.value).replaceAll('🏆 ', '').replaceAll(' জিতেছে!', '')}')
              .join('\n');
        });
        unawaited(GuestDataService.clearGame());
        return;
      }
      setState(() {
        _hasRolledDice = false;
        _statusMessage = '${_winnerMessageForColor(color)} — ${_winnerColors.length == 1 ? 'প্রথম' : _winnerColors.length == 2 ? 'দ্বিতীয়' : 'তৃতীয়'} স্থান! খেলা চলবে।';
      });
      unawaited(_saveLocalGame());
      _advanceLocalTurn();
      return;
    }
    if (diceValue == 6 || wasCaptured || reachedHome) {
      setState(() {
        _hasRolledDice = false;
        _isMyTurn = widget.isLocalMultiplayer || _currentTurnIndex == 0;
        myColor = _activeTurnColor;
        _statusMessage = wasCaptured
            ? (_isMyTurn ? 'ঘুঁটি কেটেছেন! আবার আপনার চাল।' : '${_activeLocalPlayer} ঘুঁটি কেটেছে, আবার খেলছে…')
            : (_isMyTurn ? (reachedHome ? 'ঘুঁটি ঘরে পৌঁছেছে! আবার আপনার চাল।' : 'ছক্কা! আবার আপনার চাল।') : '${_activeLocalPlayer} আবার খেলছে…');
      });
      unawaited(_saveLocalGame());
      if (widget.isComputerMode && !_isMyTurn) _scheduleComputerTurn();
    } else {
      _advanceLocalTurn();
    }
  }

  void _listenGameEvents() {
    _socketService.connectToServer(
      userId: widget.userId,
      onRoomUpdated: (roomCode, players, totalPlayers) {
        if (players.isNotEmpty) {
          unawaited(GuestDataService.addNotification(
            'রুম $roomCode-এ খেলোয়াড় সংযুক্ত: ${players.join(', ')}',
            actionData: {
              'type': 'reconnect_room',
              'roomCode': roomCode,
              'userId': widget.userId,
              'players': players,
              'totalPlayers': totalPlayers,
              'preferredColor': widget.preferredColor,
              'boardTheme': widget.boardTheme,
            },
          ));
        }
      },
      onStateSnapshot: (snapshot) {
        if (!mounted) return;
        final rawPositions = snapshot['positions'];
        if (rawPositions is! Map) return;
        final rawPlayers = snapshot['players'];
        final players = rawPlayers is List
            ? rawPlayers.whereType<Map>().toList()
            : <Map>[];
        final activePlayer = snapshot['activePlayer']?.toString() ?? '';
        final turnIndex = players.indexWhere((player) => player['id']?.toString() == activePlayer);
        final pendingDice = snapshot['pendingDice'];
        // The first snapshot establishes the room baseline. Later snapshots
        // must not teleport pawns before their matching playerMoved animation.
        final isInitialSnapshot = !_hasReceivedInitialOnlineSnapshot;
        _hasReceivedInitialOnlineSnapshot = true;
        var hasUnanimatedPositionChange = false;
        var wasCaptured = false;
        for (final color in colorsList) {
          final values = rawPositions[color];
          if (values is List && values.length == 4) {
            for (var i = 0; i < 4; i++) {
              final previous = _gutiPositions[color]![i];
              final rawNext = values[i];
              if (rawNext is! num) continue;
              final next = rawNext.toInt();
              if (next < 0 || next > maxPosition) continue;
              if (previous > 0 && next == 0) wasCaptured = true;
            }
          }
        }
        setState(() {
          for (final color in colorsList) {
            final values = rawPositions[color];
            if (values is List && values.length == 4) {
              _gutiPositions[color] = values.asMap().entries.map((entry) {
                final tokenKey = '$color-${entry.key}';
                final rawPosition = entry.value;
                if (rawPosition is! num) return _gutiPositions[color]![entry.key];
                final serverPosition = rawPosition.toInt();
                if (serverPosition < 0 || serverPosition > maxPosition) {
                  return _gutiPositions[color]![entry.key];
                }
                if (!isInitialSnapshot &&
                    serverPosition != _gutiPositions[color]![entry.key]) {
                  // A stateSnapshot can arrive before playerMoved on another
                  // device. Hold the new value so the matching pawn event can
                  // animate from the currently visible square instead of jumping.
                  hasUnanimatedPositionChange = true;
                  if (!_queuedOnlineMoveTargets.containsKey(tokenKey)) {
                    _pendingSnapshotPositions[tokenKey] = serverPosition;
                  }
                  return _gutiPositions[color]![entry.key];
                }
                if (_isSubmittingMove || _onlineQueuedMoveCount > 0 || _animatingTokens.isNotEmpty) {
                  if (!_queuedOnlineMoveTargets.containsKey(tokenKey)) {
                    _pendingSnapshotPositions[tokenKey] = serverPosition;
                  }
                  return _gutiPositions[color]![entry.key];
                }
                return serverPosition;
              }).toList();
            }
          }
          if (players.isNotEmpty) {
            _playerColorById.clear();
            for (final player in players) {
              final id = player['id']?.toString() ?? '';
              final color = player['color']?.toString() ?? '';
              if (id.isNotEmpty && _gutiPositions.containsKey(color)) {
                _playerColorById[id] = color;
              }
            }
            final assignedColors = players
                .map((player) => player['color']?.toString() ?? '')
                .where((color) => _gutiPositions.containsKey(color))
                .toList();
            if (assignedColors.length == players.length) {
              colorsList = assignedColors;
              final ownIndex = players.indexWhere((player) => player['id']?.toString() == widget.userId);
              if (ownIndex >= 0) myColor = assignedColors[ownIndex];
            }
          }
          if (turnIndex >= 0) _currentTurnIndex = turnIndex;
          _isMyTurn = activePlayer == widget.userId;
          _hasRolledDice = pendingDice != null && _isMyTurn;
          if (pendingDice is num) {
            _diceValue = pendingDice.toInt();
            _diceValuesByColor[_activeTurnColor] = _diceValue;
            _hasVisibleDiceResult = true;
          }
          _gameFinished = snapshot['status'] == 'finished';
          if (_gameFinished) {
            _statusMessage = '🏆 ${snapshot['winner'] ?? 'খেলোয়াড়'} গেম জিতেছেন!';
          }
        });
        if (wasCaptured) HapticFeedback.mediumImpact();
        if (hasUnanimatedPositionChange) {
          _snapshotReconcileTimer?.cancel();
          _snapshotReconcileTimer = Timer(const Duration(seconds: 3), () {
            if (!mounted || _onlineQueuedMoveCount > 0) return;
            final positions = Map<String, int>.from(_pendingSnapshotPositions);
            _pendingSnapshotPositions.clear();
            if (positions.isEmpty) return;
            setState(() {
              for (final entry in positions.entries) {
                final parts = entry.key.split('-');
                if (parts.length != 2) continue;
                final index = int.tryParse(parts[1]);
                if (index == null || !_gutiPositions.containsKey(parts[0]) || index < 0 || index > 3) continue;
                _gutiPositions[parts[0]]![index] = entry.value;
              }
            });
          });
        }
      },
      onTurnUpdate: (isMyTurn, activePlayer) {
        _diceTimer?.cancel();
        _diceTimer = null;
        _diceResponseTimer?.cancel();
        _diceResponseTimer = null;
        _isAwaitingDiceResult = false;
        setState(() {
          _isRolling = false;
          _rollingDiceColor = null;
          _hasVisibleDiceResult = false;
          _isMyTurn = isMyTurn;
          _hasRolledDice = false;
          _statusMessage = isMyTurn
              ? "আপনার চাল! দান চালুন। 🎲"
              : "$activePlayer এর চালের অপেক্ষা...";
        });
      },
      onPlayerMoved: (color, gutiIndex, newPosition, diceValue) {
        // Never animate a different local pawn if the server echoes a mismatched
        // index. The pending move timeout will reconcile from the next snapshot.
        if (_pendingMoveColor != null &&
            color == _pendingMoveColor &&
            gutiIndex != _pendingMoveIndex) {
          if (mounted) setState(() => _statusMessage = 'সার্ভার থেকে ভুল ঘুঁটির তথ্য এসেছে। গেমের অবস্থা পুনরায় মিলিয়ে নেওয়া হচ্ছে।');
          return;
        }
        if (color == _pendingMoveColor && gutiIndex == _pendingMoveIndex) {
          _moveResponseTimer?.cancel();
          _moveResponseTimer = null;
          _pendingMoveColor = null;
          _pendingMoveIndex = null;
          if (mounted) setState(() => _isSubmittingMove = false);
        }
        // The server event identifies the exact pawn and is authoritative
        // for its destination. Keep snapshots from overwriting it mid-animation.
        final tokenKey = '$color-$gutiIndex';
        final currentPosition = _gutiPositions[color]![gutiIndex];
        final expectedPosition = currentPosition == 0 ? 1 : currentPosition + diceValue;
        if (newPosition != expectedPosition || expectedPosition > maxPosition) {
          if (mounted) setState(() => _statusMessage = 'চালের তথ্য মেলেনি—সার্ভারের অবস্থার সঙ্গে বোর্ড মিলিয়ে নেওয়া হচ্ছে।');
          return;
        }
        _snapshotReconcileTimer?.cancel();
        _queuedOnlineMoveTargets[tokenKey] = newPosition;
        _pendingSnapshotPositions.remove(tokenKey);
        _animateOnlineTokenMove(color, gutiIndex, newPosition);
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
          _rollingDiceColor = null;
          // gameStatus is also used for ordinary informational messages. It
          // does not prove that a pending pawn move was accepted or rejected.
          // Keep the move lock and its response timer until playerMoved or a
          // reconciliation timeout confirms the authoritative board state.
          _statusMessage = status;
        });
      },
      onDiceRolled: (playerId, diceValue) {
        _diceResponseTimer?.cancel();
        _diceResponseTimer = null;
        _isAwaitingDiceResult = false;
        final rollingColor = _playerColorById[playerId] ?? _activeTurnColor;
        _animateDice(rollingColor, diceValue, () {
          if (!mounted) return;
          if (playerId == widget.userId) {
            final movableTokens = List<int>.generate(4, (i) => i)
                .where((i) => _isGutiMovable(myColor, i, diceValue))
                .toList(growable: false);
            setState(() {
              _hasRolledDice = true;
              _statusMessage = movableTokens.isEmpty
                  ? "এই দানে কোনো ঘুঁটি চালানো যাবে না।"
                  : movableTokens.length == 1
                      ? "একটিমাত্র ঘুঁটি চালানো সম্ভব—স্বয়ংক্রিয়ভাবে চাল দেওয়া হচ্ছে।"
                      : (diceValue == 6
                          ? "ছক্কা! একটি ঘুঁটি বেছে নিন। ✨"
                          : "হাইলাইট করা ঘুঁটি বেছে নিন।");
            });
            // If exactly one pawn is legal, there is no choice to make:
            // submit that pawn automatically. Never auto-move when multiple
            // pawns are legal; the player must choose the intended pawn.
            if (movableTokens.length == 1) {
              _onGutiTap(myColor, movableTokens.single);
            }
            // The authoritative server automatically skips turns with no legal moves.
          }
        });
      },
    );
  }

  Future<void> _celebrateTokenHome(String color, int index) async {
    if (!mounted) return;
    unawaited(_playEventSound('audio/home.wav'));
    final tokenKey = '$color-$index';
    setState(() {
      _celebratingTokenKey = tokenKey;
      _statusMessage = '🏠 ঘুঁটি ঘরে পৌঁছেছে! আবার চাল পাবেন।';
    });
    HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 950));
    if (!mounted) return;
    setState(() {
      if (_celebratingTokenKey == tokenKey) _celebratingTokenKey = null;
    });
  }

  Future<void> _animateOnlineTokenMove(String color, int index, int target) {
    if (!mounted || !_gutiPositions.containsKey(color) || index < 0 || index > 3) {
      return Future<void>.value();
    }

    // Count synchronously before appending so snapshots arriving during this
    // event burst are deferred for every pawn, not just the moving pawn.
    _onlineQueuedMoveCount++;
    final queued = _onlineMoveQueue.catchError((_) {}).then((_) {
      return _runOnlineTokenMove(color, index, target);
    });
    _onlineMoveQueue = queued;
    return queued.whenComplete(() {
      if (_onlineQueuedMoveCount > 0) _onlineQueuedMoveCount--;
      if (!mounted || _onlineQueuedMoveCount != 0) return;

      // Reconcile all pawns together only after the entire event burst has
      // finished. This prevents yard/home pawns from jumping behind a mover.
      final positions = Map<String, int>.from(_pendingSnapshotPositions);
      _pendingSnapshotPositions.clear();
      _queuedOnlineMoveTargets.clear();
      if (positions.isEmpty) return;
      setState(() {
        for (final entry in positions.entries) {
          final parts = entry.key.split('-');
          if (parts.length != 2) continue;
          final colorKey = parts[0];
          final indexKey = int.tryParse(parts[1]);
          if (indexKey == null ||
              !_gutiPositions.containsKey(colorKey) ||
              indexKey < 0 ||
              indexKey > 3) continue;
          _gutiPositions[colorKey]![indexKey] = entry.value;
          _visualTokenCells.remove(entry.key);
          _animatingTokens.remove(entry.key);
        }
      });
    });
  }

  Future<void> _runOnlineTokenMove(String color, int index, int target) async {
    if (!mounted) return;
    final tokenKey = '$color-$index';
    final start = _gutiPositions[color]![index];
    _animatingTokens.add(tokenKey);
    try {
      if (target > start) {
        for (var step = start == 0 ? 1 : start + 1; step <= target; step++) {
          if (!mounted) return;
          await _animateTokenStep(color, index, step == 1 && start == 0 ? 0 : step - 1, step);
        }
      } else if (target < start) {
        // A captured online token retraces its own route one square at a time.
        for (var step = start; step > target; step--) {
          if (!mounted) return;
          await _animateTokenStep(color, index, step, step - 1);
        }
      }
    } finally {
      _animatingTokens.remove(tokenKey);
      _visualTokenCells.remove(tokenKey);
    }
    if (target == maxPosition && start < maxPosition) {
      await _celebrateTokenHome(color, index);
    }
  }

  Future<void> _animateTokenStep(
    String color,
    int index,
    int fromProgress,
    int toProgress,
  ) async {
    if (!mounted) return;
    // Exactly one sound is triggered for each square advanced.
    unawaited(_playMoveStepSound());
    final tokenKey = '$color-$index';
    final fromCell = _cellForToken(color, fromProgress, index);
    final toCell = _cellForToken(color, toProgress, index);
    final fromRow = fromCell[0];
    final fromCol = fromCell[1];
    final toRow = toCell[0];
    final toCol = toCell[1];
    final isDiagonal = fromProgress > 0 &&
        fromProgress < 52 &&
        toProgress > 0 &&
        toProgress < 52 &&
        (fromRow - toRow).abs() == 1 &&
        (fromCol - toCol).abs() == 1;

    if (isDiagonal) {
      // Take the horizontal side of the corner first, then turn vertically.
      setState(() => _visualTokenCells[tokenKey] = Offset(toCol.toDouble(), fromRow.toDouble()));
      await Future.delayed(const Duration(milliseconds: 55));
      if (!mounted) return;
    }

    setState(() {
      _gutiPositions[color]![index] = toProgress;
      _visualTokenCells.remove(tokenKey);
    });
    await Future.delayed(const Duration(milliseconds: 110));
  }

  // ⚔️ ঘুঁটি কাটার লজিক (লুডু কিং স্টাইল)

  Future<bool> _checkGutiCut(String movingColor, int targetProgress) async {
    if (targetProgress < 1 || targetProgress > 51) return false;
    final targetTrack = (_startOffsets[movingColor]! + targetProgress - 1) % 52;
    const safeZones = [0,8,13,21,26,34,39,47];
    if (safeZones.contains(targetTrack)) return false;

    // Keep captured tokens on the board while they visibly retrace their
    // own route, one cell at a time, before placing them back in the yard.
    final capturedTokens = <MapEntry<String, int>>[];
    for (final entry in _gutiPositions.entries) {
      if (entry.key == movingColor) continue;
      for (var i = 0; i < 4; i++) {
        final progress = entry.value[i];
        if (progress < 1 || progress > 51) continue;
        final otherTrack = (_startOffsets[entry.key]! + progress - 1) % 52;
        if (otherTrack == targetTrack) {
          capturedTokens.add(MapEntry(entry.key, i));
          _statusMessage = '💥 ' + entry.key.toUpperCase() + ' এর ঘুঁটি কাটা গেছে!';
        }
      }
    }

    for (final token in capturedTokens) {
      final capturedColor = token.key;
      final capturedIndex = token.value;
      final startingProgress = _gutiPositions[capturedColor]![capturedIndex];
      for (var step = startingProgress; step > 0; step--) {
        if (!mounted) return capturedTokens.isNotEmpty;
        await _animateTokenStep(capturedColor, capturedIndex, step, step - 1);
      }
    }
    return capturedTokens.isNotEmpty;
  }

  void _animateDice(String color, int finalValue, VoidCallback onComplete) {
    _diceTimer?.cancel();
    if (!mounted) return;
    unawaited(_playDiceRollSound());
    setState(() {
      _isRolling = true;
      _rollingDiceColor = color;
      _diceRollProgress = 0;
      _hasVisibleDiceResult = false;
    });
    var counter = 0;
    _diceTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      counter++;
      setState(() {
        _diceValue = Random().nextInt(6) + 1;
        _diceValuesByColor[color] = _diceValue;
        _diceRollProgress = (counter / 20).clamp(0.0, 1.0);
      });
      if (counter >= 20) {
        timer.cancel();
        _diceTimer = null;
        if (!mounted) return;
        setState(() {
          _diceValue = finalValue;
          _diceValuesByColor[color] = finalValue;
          _diceRollProgress = 1;
          _isRolling = false;
          _hasVisibleDiceResult = true;
        });
        onComplete();
      }
    });
  }

  void _handleDiceRoll() {
    if (!_isMyTurn || _isRolling || _hasRolledDice || _isAwaitingDiceResult) return;
    if (widget.isComputerMode || widget.isLocalMultiplayer) {
      _rollLocalDice();
      return;
    }

    setState(() {
      _isAwaitingDiceResult = true;
      _isRolling = true;
      _rollingDiceColor = _activeTurnColor;
      _diceRollProgress = 0;
      _hasVisibleDiceResult = false;
      _statusMessage = 'দান ঘুরছে… সার্ভারের ফলাফলের অপেক্ষা করুন।';
    });

    // Show an immediate rolling animation while the server decides the result.
    _diceTimer?.cancel();
    _diceTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted || !_isAwaitingDiceResult) {
        timer.cancel();
        return;
      }
      setState(() {
        _diceValue = Random().nextInt(6) + 1;
        _diceValuesByColor[_rollingDiceColor ?? _activeTurnColor] = _diceValue;
        _diceRollProgress = (_diceRollProgress + .13) % 1.0;
      });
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
        _rollingDiceColor = null;
        _statusMessage = 'সার্ভার থেকে দান পাওয়া যায়নি। সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।';
      });
    });

    _socketService.sendDiceRoll(widget.roomCode);
  }

  Future<void> _playDiceRollSound() async {
    if (!_soundEnabled) return;
    try {
      await _diceAudioPlayer.stop();
      await _diceAudioPlayer.setReleaseMode(ReleaseMode.stop);
      await _diceAudioPlayer.play(
        AssetSource('audio/dice_roll.wav'),
        volume: .95,
      );
    } catch (_) {
      // Audio is optional and must never interrupt gameplay.
    }
  }

  // Each square gets its own short-lived player. Do not stop/restart a shared
  // player here: rapid animation steps would cut off earlier sounds entirely.
  Future<void> _playMoveStepSound() async {
    if (!_soundEnabled) return;
    AudioPlayer? stepPlayer;
    try {
      stepPlayer = AudioPlayer();
      await stepPlayer.setReleaseMode(ReleaseMode.stop);
      await stepPlayer.play(
        AssetSource('audio/token_step.wav'),
        volume: .9,
      );
      await stepPlayer.onPlayerComplete.first.timeout(
        const Duration(milliseconds: 500),
        onTimeout: () {},
      );
    } catch (_) {
      // Continue the move even when sound playback is unavailable.
    } finally {
      if (stepPlayer != null) {
        await stepPlayer.dispose();
      }
    }
  }

  Future<void> _playEventSound(String asset) async {
    if (!_soundEnabled) return;
    try {
      await _eventAudioPlayer.stop();
      await _eventAudioPlayer.setReleaseMode(ReleaseMode.stop);
      await _eventAudioPlayer.play(AssetSource(asset), volume: .9);
    } catch (_) {}
  }

  bool _isGutiMovable(String color, int index, int diceVal) {
    int currentPos = _gutiPositions[color]![index];
    if (currentPos == 0 && diceVal == 6) return true;
    if (currentPos > 0 && currentPos + diceVal <= maxPosition) return true;
    return false;
  }

  void _onGutiTap(String color, int gutiIndex) {
    if (!_isMyTurn || !_hasRolledDice || _isSubmittingMove) return;

    // A tap must move exactly the pawn that was tapped. Never substitute
    // another pawn merely because it shares the same board square.
    if (color != myColor || !_isGutiMovable(myColor, gutiIndex, _diceValue)) {
      return;
    }
    final selectedIndex = gutiIndex;
    HapticFeedback.selectionClick();

    if (widget.isComputerMode || widget.isLocalMultiplayer) {
      _completeLocalMove(myColor, selectedIndex, _diceValue);
      return;
    }
    final currentPos = _gutiPositions[myColor]![selectedIndex];
    final nextPos = currentPos == 0 ? 1 : currentPos + _diceValue;
    setState(() {
      _isSubmittingMove = true;
      _pendingMoveColor = myColor;
      _pendingMoveIndex = selectedIndex;
    });
    _moveResponseTimer?.cancel();
    _moveResponseTimer = Timer(const Duration(seconds: 8), () {
      if (!mounted || !_isSubmittingMove) return;
      _moveResponseTimer = null;
      setState(() {
        _isSubmittingMove = false;
        _pendingMoveColor = null;
        _pendingMoveIndex = null;
        _statusMessage = 'চালটি সার্ভার নিশ্চিত করেনি। সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।';
        for (final entry in _pendingSnapshotPositions.entries) {
          final parts = entry.key.split('-');
          if (parts.length != 2) continue;
          final index = int.tryParse(parts[1]);
          if (index != null && _gutiPositions.containsKey(parts[0]) && index >= 0 && index < 4) {
            _gutiPositions[parts[0]]![index] = entry.value;
          }
        }
        _pendingSnapshotPositions.clear();
        _queuedOnlineMoveTargets.clear();
      });
    });
    _socketService.sendMove(widget.roomCode, myColor, selectedIndex, nextPos, _diceValue);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _diceTimer?.cancel();
    _diceResponseTimer?.cancel();
    _moveResponseTimer?.cancel();
    _snapshotReconcileTimer?.cancel();
    _aiTimer?.cancel();
    _yardAnimationTimer?.cancel();
    unawaited(_diceAudioPlayer.dispose());
    unawaited(_moveAudioPlayer.dispose());
    unawaited(_eventAudioPlayer.dispose());
    if (!widget.isComputerMode && !widget.isLocalMultiplayer) _socketService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1022),
      appBar: null,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF25265C), Color(0xFF121A3D), Color(0xFF102B3C), Color(0xFF17112F)],
            stops: [0.0, 0.38, 0.72, 1.0],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Use both viewport dimensions so the board grows as large as possible
            // without clipping on narrow, tall, short, or landscape displays.
            final maxBoardByWidth = min(constraints.maxWidth - 12, 548.0);
            final maxBoardByHeight = (constraints.maxHeight - 330) / 1.25;
            final boardSize = min(maxBoardByWidth, maxBoardByHeight)
                .clamp(220.0, 900.0).toDouble();
            final diceGutter = (boardSize * .24).clamp(92.0, 112.0).toDouble();
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 44),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Material(
                            color: const Color(0xFF292B55),
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: 'ফিরে যান',
                              onPressed: () {
                                if (Navigator.of(context).canPop()) {
                                  Navigator.of(context).pop();
                                } else {
                                  Navigator.of(context).maybePop();
                                }
                              },
                              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                            ),
                          ),
                          const Spacer(),
                          const Expanded(
                            flex: 3,
                            child: Text('ULM Ludo Online', textAlign: TextAlign.center,
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white, fontSize: 14,
                                fontWeight: FontWeight.w900, letterSpacing: .5)),
                          ),
                          const Spacer(),
                          PopupMenuButton<String>(
                            tooltip: 'গেম অপশন',
                            color: const Color(0xFF24264D),
                            icon: const Icon(Icons.menu_rounded, color: Color(0xFFD7D0FF), size: 28),
                            onSelected: (value) async {
                              if (value == 'save') {
                                await _saveLocalGame();
                                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('গেমটি এই ডিভাইসে সেভ হয়েছে।')));
                              } else if (value == 'restore') {
                                final saved = await GuestDataService.loadGame();
                                if (!mounted) return;
                                if (saved == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('কোনো সেভ করা গেম পাওয়া যায়নি।')));
                                } else {
                                  setState(() => _restoreSavedGame(saved));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('সেভ করা গেম রিস্টোর হয়েছে।')));
                                }
                              } else if (value == 'sound') {
                                await _toggleSound();
                              } else if (value == 'resume') {
                                if (mounted) setState(() => _statusMessage = 'গেম চলছে—আপনার চাল দিন।');
                              }
                            },
                            itemBuilder: (context) => [
                              if (widget.isComputerMode || widget.isLocalMultiplayer)
                                const PopupMenuItem(value: 'save',
                                  child: ListTile(dense: true, leading: Icon(Icons.save_rounded, color: Color(0xFFFFD77A)),
                                    title: Text('গেম সেভ করুন', style: TextStyle(color: Colors.white)))),
                              if (widget.isComputerMode || widget.isLocalMultiplayer)
                                const PopupMenuItem(value: 'restore',
                                  child: ListTile(dense: true, leading: Icon(Icons.restore_rounded, color: Color(0xFF8BFFD5)),
                                    title: Text('সেভ রিস্টোর করুন', style: TextStyle(color: Colors.white)))),
                              const PopupMenuItem(value: 'resume',
                                child: ListTile(dense: true, leading: Icon(Icons.play_arrow_rounded, color: Color(0xFF8BFFD5)),
                                  title: Text('Resume Play', style: TextStyle(color: Colors.white)))),
                              PopupMenuItem(value: 'sound',
                                child: ListTile(dense: true,
                                  leading: Icon(_soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: Color(0xFFD7D0FF)),
                                  title: Text(_soundEnabled ? 'সাউন্ড বন্ধ করুন' : 'সাউন্ড চালু করুন',
                                    style: const TextStyle(color: Colors.white)))),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (!widget.isComputerMode && !widget.isLocalMultiplayer)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                          decoration: BoxDecoration(
                            color: const Color(0xFF292B55),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFFD77A), width: 1),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.meeting_room_rounded,
                                color: Color(0xFFFFD77A), size: 19),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  widget.roomCode.trim().isEmpty
                                      ? 'রুম কোড সার্ভার থেকে আসছে…'
                                      : 'রুম কোড: ${widget.roomCode}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ),
                              if (widget.roomCode.trim().isNotEmpty)
                                IconButton(
                                  tooltip: 'রুম কোড কপি করুন',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: widget.roomCode.trim()));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('রুম কোড কপি হয়েছে।'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy_rounded,
                                    color: Color(0xFFFFD77A), size: 19),
                                ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 7),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF202344),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: const Color(0xFF666B9B), width: 1),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.casino_rounded, color: Color(0xFFFFD77A), size: 21),
                            const SizedBox(width: 9),
                            Text(
                              _hasVisibleDiceResult
                                  ? 'সর্বশেষ দান: $_diceValue'
                                  : (_isRolling ? 'ডাইস ঘুরছে…' : 'চাল দেওয়ার জন্য ডাইসে চাপ দিন'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 15,
                                fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ),
                      if (_winnerColors.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 9, bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: const Color(0xFF202344),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: const Color(0xFFFFD77A), width: 1.1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('🏆 বিজয়ীদের তালিকা',
                                style: TextStyle(color: Color(0xFFFFD77A), fontWeight: FontWeight.w900, fontSize: 12)),
                              const SizedBox(height: 5),
                              for (var i = 0; i < _winnerColors.length; i++)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Text(
                                    '${i == 0 ? '🥇 প্রথম স্থান' : i == 1 ? '🥈 দ্বিতীয় স্থান' : '🥉 তৃতীয় স্থান'}  •  ${_winnerMessageForColor(_winnerColors[i]).replaceAll('🏆 ', '').replaceAll(' জিতেছে!', '')}',
                                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      if (_gameFinished) ...[
                        AnimatedScale(
                          scale: _gameFinished ? 1 : .7,
                          duration: const Duration(milliseconds: 650),
                          curve: Curves.elasticOut,
                          child: Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFFFFE7A0), Color(0xFFFFB938), Color(0xFFDA7A1F)]),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFFFF2C2), width: 2),
                              boxShadow: const [BoxShadow(color: Color(0xAA000000), blurRadius: 20, offset: Offset(0, 8))],
                            ),
                            child: Stack(alignment: Alignment.center, children: [
                              Positioned(top: 8, left: 12, child: Icon(Icons.auto_awesome, color: Colors.white.withOpacity(.65), size: 24)),
                              Positioned(top: 12, right: 16, child: Icon(Icons.stars_rounded, color: Colors.white.withOpacity(.7), size: 27)),
                              Column(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.workspace_premium_rounded, color: Color(0xFF7B3E08), size: 54),
                                SizedBox(height: 5),
                                Text('CHAMPION', style: TextStyle(color: Color(0xFF7B3E08), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 3)),
                                Text(_statusMessage, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF512B0A), fontSize: 15, fontWeight: FontWeight.w900)),
                                Text('অসাধারণ খেলা! 🎉', style: TextStyle(color: Color(0xFF6B3B13), fontWeight: FontWeight.w800)),
                              ]),
                            ]),
                          ),
                        ),
                      ],
                      const SizedBox(height: 2),
                      SizedBox(
                        width: boardSize,
                        height: boardSize + diceGutter * 2,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: 0,
                              top: diceGutter,
                              width: boardSize,
                              height: boardSize,
                              child:                       Container(
                        padding: const EdgeInsets.all(4),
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
                          child: _buildLudoGrid(),
                        ),
                      ),
                            ),
                            // Four large 3D dice are arranged in two rows:
                            // two above the board and two below it. The side gutters
                            // remain clear, and no die overlaps the playable grid.
                            Positioned(
                              left: boardSize * .16, right: boardSize * .16, top: 0,
                              height: diceGutter,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  _buildCornerDice(_onlineDiceCornerOrder[0], diceGutter),
                                  _buildCornerDice(_onlineDiceCornerOrder[1], diceGutter),
                                ],
                              ),
                            ),
                            Positioned(
                              left: boardSize * .16, right: boardSize * .16, bottom: 0,
                              height: diceGutter,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  _buildCornerDice(_onlineDiceCornerOrder[2], diceGutter),
                                  _buildCornerDice(_onlineDiceCornerOrder[3], diceGutter),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 46),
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


  static const List<List<int>> _trackCells = [
    [6,1],[6,2],[6,3],[6,4],[6,5],[5,6],[4,6],[3,6],[2,6],[1,6],
    [0,6],[0,7],[0,8],[1,8],[2,8],[3,8],[4,8],[5,8],[6,9],[6,10],
    [6,11],[6,12],[6,13],[6,14],[7,14],[8,14],[8,13],[8,12],[8,11],
    [8,10],[8,9],[9,8],[10,8],[11,8],[12,8],[13,8],[14,8],[14,7],
    [14,6],[13,6],[12,6],[11,6],[10,6],[9,6],[8,5],[8,4],[8,3],
    [8,2],[8,1],[8,0],[7,0],[6,0]
  ];
  static const Map<String, int> _startOffsets = {'green':0,'yellow':13,'red':26,'blue':39};
  static const Map<String, List<List<int>>> _homeLanes = {
    'green':[[7,1],[7,2],[7,3],[7,4],[7,5],[7,6]],
    'yellow':[[1,7],[2,7],[3,7],[4,7],[5,7],[6,7]],
    'red':[[7,13],[7,12],[7,11],[7,10],[7,9],[7,8]],
    'blue':[[13,7],[12,7],[11,7],[10,7],[9,7],[8,7]]
  };
  static const Map<String, List<List<int>>> _homeSlots = {
    'green':[[1,1],[1,4],[4,1],[4,4]],
    'yellow':[[1,10],[1,13],[4,10],[4,13]],
    'blue':[[10,1],[10,4],[13,1],[13,4]],
    'red':[[10,10],[10,13],[13,10],[13,13]]
  };

  Color _colorFor(String color) {
    switch (color) {
      case 'green': return const Color(0xFF16A765);
      case 'yellow': return const Color(0xFFFFC928);
      case 'red': return const Color(0xFFE74747);
      default: return const Color(0xFF268BEA);
    }
  }

  List<int> _cellForToken(String color, int progress, int tokenIndex) {
    if (progress == 0) return _homeSlots[color]![tokenIndex];
    if (progress >= 52) return _homeLanes[color]![progress - 52];
    return _trackCells[(_startOffsets[color]! + progress - 1) % 52];
  }

  String _themeImage() {
    switch (widget.boardTheme) {
      case 'nature':
        return 'https://images.unsplash.com/photo-1511497584788-876760111969?auto=format&fit=crop&w=900&q=85';
      case 'ocean':
        return 'https://images.unsplash.com/photo-1518837695005-2083093ee35b?auto=format&fit=crop&w=900&q=85';
      case 'galaxy':
        return 'https://images.unsplash.com/photo-1462331940025-496dfbfc7564?auto=format&fit=crop&w=900&q=85';
      default:
        return 'https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&w=900&q=85';
    }
  }

  Widget _buildAnimatedHomeCorner(String color, double cellSize) {
    final accent = _colorFor(color);
    final isActiveCorner = colorsList.isNotEmpty && color == _activeTurnColor;
    final pulse = isActiveCorner ? .5 + .5 * sin(_yardAnimationPhase) : 0.0;
    // Only the current player's corner animates; inactive corners stay still.
    // Slightly inset home pads leave more breathing room around the track.
    final cornerSize = cellSize * 5.75;
    final isRight = color == 'yellow' || color == 'red';
    final isBottom = color == 'blue' || color == 'red';
    final icon = switch (color) {
      'green' => Icons.forest_rounded,
      'yellow' => Icons.workspace_premium_rounded,
      'blue' => Icons.waves_rounded,
      _ => Icons.local_fire_department_rounded,
    };
    final Widget emblem = !isActiveCorner
        ? Icon(icon, color: Colors.white, size: cellSize * 1.25)
        : switch (color) {
            'green' => Transform.scale(scale: .96 + pulse * .08, child: Icon(icon, color: Colors.white, size: cellSize * 1.25)),
            'yellow' => Transform.rotate(angle: _yardAnimationPhase * .22, child: Icon(icon, color: Colors.white, size: cellSize * 1.25)),
            'blue' => Transform.translate(offset: Offset(0, sin(_yardAnimationPhase * 1.2) * cellSize * .1), child: Icon(icon, color: Colors.white, size: cellSize * 1.25)),
            _ => Transform.scale(scale: .94 + pulse * .1, child: Icon(icon, color: Colors.white, size: cellSize * 1.25)),
          };
    return Positioned(
      left: isRight ? cellSize * 9.125 : cellSize * .125,
      top: isBottom ? cellSize * 9.125 : cellSize * .125,
      width: cornerSize,
      height: cornerSize,
      child: IgnorePointer(
        child: Container(
          margin: EdgeInsets.all(cellSize * .08),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(cellSize * .34),
            border: Border.all(color: Colors.white.withOpacity(.75), width: 1.5),
            boxShadow: [
              BoxShadow(color: accent.withOpacity(.34 + pulse * .2), blurRadius: 14 + pulse * 7, spreadRadius: 1),
              BoxShadow(color: Colors.black.withOpacity(.28), blurRadius: 8, offset: const Offset(2, 5)),
            ],
          ),
          child: Stack(fit: StackFit.expand, children: [
            Image.network(_themeImage(), fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => DecoratedBox(decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color.lerp(Colors.white, accent, .2)!, accent, Color.lerp(accent, Colors.black, .35)!])))),
            DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment(-1 + 2 * ((_yardAnimationPhase % 6.28) / 6.28), -1), end: Alignment(1, 1), colors: _customMotionPalette(_customIndex(1)), stops: const [0,.55,1]))),
            DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [accent.withOpacity(.48), accent.withOpacity(.68), Color.lerp(accent, Colors.black, .55)!.withOpacity(.78)]))),
            DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(
              center: const Alignment(-.7, -.8), radius: 1.1,
              colors: [Colors.white.withOpacity(.35), Colors.transparent]))),
            Center(child: AnimatedScale(scale: 1 + pulse * .055, duration: const Duration(milliseconds: 180),
              child: Container(
                padding: EdgeInsets.all(cellSize * .22),
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withOpacity(.18),
                  border: Border.all(color: Colors.white.withOpacity(.45)),
                  boxShadow: [BoxShadow(color: accent.withOpacity(.5), blurRadius: 13)]),
                child: emblem))),
          ]),
        ),
      ),
    );
  }


  Widget _buildCornerDice(String color, double cellSize) {
    final isCurrentPlayer = colorsList.contains(color) && color == _activeTurnColor;
    final isThisDiceRolling = _isRolling && _rollingDiceColor == color;
    final isEnabled = isCurrentPlayer &&
        _isMyTurn &&
        !_isRolling &&
        !_hasRolledDice &&
        !_isAwaitingDiceResult &&
        !_gameFinished &&
        !_winnerColors.contains(color);
    final accent = _colorFor(color);
    final size = (cellSize * .46).clamp(22.0, 37.0);
    final progress = isThisDiceRolling ? _diceRollProgress : 0.0;
    final shownValue = _diceValuesByColor[color] ?? 1;
    final settledValue = isThisDiceRolling ? shownValue : (_hasVisibleDiceResult && isCurrentPlayer ? _diceValue : shownValue);

    Widget face(int value, {double shade = 0}) {
      const pipLayout = <int, List<Offset>>{
        1: [Offset(.5, .5)],
        2: [Offset(.73, .27), Offset(.27, .73)],
        3: [Offset(.73, .27), Offset(.5, .5), Offset(.27, .73)],
        4: [Offset(.27, .27), Offset(.73, .27), Offset(.27, .73), Offset(.73, .73)],
        5: [Offset(.27, .27), Offset(.73, .27), Offset(.5, .5), Offset(.27, .73), Offset(.73, .73)],
        6: [Offset(.27, .25), Offset(.27, .5), Offset(.27, .75), Offset(.73, .25), Offset(.73, .5), Offset(.73, .75)],
      };
      const diceFinishes = [Color(0xFFF8FAFF), Color(0xFFE9D9B7), Color(0xFFD7E7F5), Color(0xFFE6D9F5), Color(0xFFD5E4DC), Color(0xFFF1D7D1), Color(0xFFD9C5A5), Color(0xFFB9D4D8), Color(0xFFE6C8D8), Color(0xFFC8D0E8), Color(0xFFD6D0C4), Color(0xFFB8C6D9), Color(0xFFE9D8A6), Color(0xFFC4DCCB), Color(0xFFD9C4F1), Color(0xFFE0B7A7), Color(0xFFBFC9D2), Color(0xFFE4E7EC), Color(0xFFB8D7C9), Color(0xFFF0D4A8)];
      final finish = diceFinishes[_customIndex(3) % diceFinishes.length];
      final faceColor = Color.lerp(finish, accent, .06 + shade * .12)!;
      final pipSize = size * .165;
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * ([.12, .28, .38, .08, .22, .16, .32, .10, .42, .20, .05, .34, .18, .46, .14, .25, .07, .39, .21, .30][_customIndex(3) % 20])),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(faceColor, Colors.white, .22)!,
              faceColor,
              Color.lerp(faceColor, Colors.black, .13 + shade * .12)!,
            ],
          ),
          border: Border.all(
            color: Color.lerp(Colors.white, accent, .28)!,
            width: max(1.0, size * .025),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.22 + shade * .12),
              blurRadius: size * .10,
              offset: Offset(size * .025, size * .045),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: size * .07,
              left: size * .11,
              width: size * .30,
              height: size * .075,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.72),
                  borderRadius: BorderRadius.circular(size),
                ),
              ),
            ),
            for (final point in pipLayout[value]!)
              Positioned(
                left: point.dx * size - pipSize / 2,
                top: point.dy * size - pipSize / 2,
                child: Container(
                  width: pipSize,
                  height: pipSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF28243A),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.20),
                        blurRadius: pipSize * .18,
                        offset: Offset(0, pipSize * .10),
                      ),
                      const BoxShadow(
                        color: Colors.white24,
                        blurRadius: 1,
                        offset: Offset(-.5, -.5),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    // Multiple full tumbling rotations, then a smooth settle on the result.
    final easedRoll = Curves.easeOutCubic.transform(progress);
    final rollX = isThisDiceRolling
        ? (1 - easedRoll) * 2 * pi * 3.2 + sin(progress * 8 * pi) * .22
        : 0.0;
    final rollY = isThisDiceRolling
        ? (1 - easedRoll) * 2 * pi * 4.1 + cos(progress * 7 * pi) * .18
        : 0.0;
    final rollZ = isThisDiceRolling
        ? (1 - easedRoll) * 2 * pi * 2.4
        : 0.0;

    return Container(
      width: max(78.0, size * 1.42),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, Colors.white, isEnabled ? .20 : .08)!,
            Color.lerp(accent, Colors.black, .48)!,
          ],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isCurrentPlayer ? const Color(0xFFFFE7A0) : Colors.white24,
          width: isCurrentPlayer ? 1.4 : .8,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(isCurrentPlayer ? .32 : .12),
            blurRadius: isCurrentPlayer ? 12 : 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: isCurrentPlayer ? 1 : .48,
            child: Transform.translate(
              offset: isCurrentPlayer && !isThisDiceRolling
                  ? Offset(sin(_yardAnimationPhase) * size * .035, 0)
                  : Offset.zero,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: isEnabled ? _handleDiceRoll : null,
                child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, .0018)
                  ..rotateX(rollX)
                  ..rotateY(rollY)
                  ..rotateZ(rollZ),
                child: SizedBox(
                  width: size + size * .16,
                  height: size + size * .16,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Extruded lower/right body gives the die visible thickness.
                      Positioned(
                        left: size * .105,
                        top: size * .105,
                        child: Container(
                          width: size,
                          height: size,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(size * .19),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color.lerp(accent, Colors.black, .22)!,
                                Color.lerp(accent, Colors.black, .68)!,
                              ],
                            ),
                            border: Border.all(
                              color: Color.lerp(accent, Colors.black, .72)!,
                              width: max(1.0, size * .035),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(.42),
                                blurRadius: size * .16,
                                offset: Offset(0, size * .08),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Front face always carries the exact rolled value.
                      Positioned(
                        left: 0,
                        top: 0,
                        child: face(settledValue),
                      ),
                    ],
                  ),
                ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          SizedBox(
            width: 68,
            height: 27,
            child: ElevatedButton(
              onPressed: isEnabled ? _handleDiceRoll : null,
              style: ElevatedButton.styleFrom(
                elevation: isEnabled ? 5 : 0,
                padding: EdgeInsets.zero,
                backgroundColor: isEnabled
                    ? Color.lerp(accent, Colors.white, .12)
                    : (isCurrentPlayer ? const Color(0xFF315C53) : const Color(0xFF34364D)),
                disabledBackgroundColor:
                    isCurrentPlayer ? const Color(0xFF315C53) : const Color(0xFF34364D),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white70,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: isCurrentPlayer ? Colors.white70 : Colors.white24,
                    width: 1,
                  ),
                ),
              ),
              child: Text(
                isThisDiceRolling
                    ? 'ROLLING'
                    : (isEnabled ? 'ROLL' : (isCurrentPlayer && _hasRolledDice ? 'DONE' : 'WAIT')),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int get _onlineBoardQuarterTurns {
    if (widget.isComputerMode || widget.isLocalMultiplayer) return 0;

    // Keep the bottom-side players in the canonical orientation. Rotate
    // only the top-side player's local view by 180 degrees so their own
    // corner appears at the bottom on their phone. This is presentation-only;
    // canonical token coordinates, turns and server state remain unchanged.
    // Canonical seats: blue (bottom-left), red (bottom-right),
    // yellow (top-right), green (top-left). Only top-side seats rotate.
    switch (myColor) {
      case 'green':
      case 'yellow':
        return 2;
      default:
        return 0;
    }
  }

  List<String> get _onlineDiceCornerOrder {
    switch (_onlineBoardQuarterTurns) {
      case 1: return const ['blue', 'green', 'red', 'yellow'];
      case 2: return const ['red', 'blue', 'yellow', 'green'];
      case 3: return const ['yellow', 'red', 'green', 'blue'];
      default: return const ['green', 'yellow', 'blue', 'red'];
    }
  }

  Offset _stackedTokenOffset(int index, int count) {
    if (count <= 1) return Offset.zero;
    if (count == 2) return Offset(index == 0 ? -.21 : .21, 0);
    if (count == 3) {
      const positions = [Offset(-.20, -.16), Offset(.20, -.16), Offset(0, .20)];
      return positions[index];
    }
    if (count == 4) {
      const positions = [
        Offset(-.21, -.21), Offset(.21, -.21),
        Offset(-.21, .21), Offset(.21, .21),
      ];
      return positions[index];
    }
    final columnCount = min(4, count);
    final row = index ~/ columnCount;
    final column = index % columnCount;
    final rowCount = (count / columnCount).ceil();
    return Offset(
      (column - (columnCount - 1) / 2) * .17,
      (row - (rowCount - 1) / 2) * .17,
    );
  }

  Widget _buildLudoGrid() {
    return RotatedBox(
      quarterTurns: _onlineBoardQuarterTurns,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cellSize = constraints.maxWidth / 15;
          final tokenSize = (cellSize * .88).clamp(16.0, 32.0);
          final visibleTokens = <Widget>[];
          final tokensByCell = <String, List<String>>{};
          for (final color in colorsList) {
            for (var i = 0; i < 4; i++) {
              final cell = _cellForToken(color, _gutiPositions[color]![i], i);
              // Stack membership must follow the exact cell currently being
              // painted, including a pawn's temporary corner-transition cell.
              final visualCell = _visualTokenCells['$color-$i'] ??
                  Offset(cell[1].toDouble(), cell[0].toDouble());
              final key = visualCell.dy.round().toString() + '-' +
                  visualCell.dx.round().toString();
              tokensByCell.putIfAbsent(key, () => <String>[]).add('$color-$i');
            }
          }

          // Keep a pawn's slot fixed on a square even when the stack shrinks.
          // Otherwise the remaining pawn recenters and appears to move by itself.
          const stableSlots = <Offset>[
            Offset(-.29, -.29), Offset(.29, -.29),
            Offset(-.29, .29), Offset(.29, .29),
          ];
          // Remove offsets belonging to pawns that have left a square.
          // Without pruning, a pawn returning later can inherit a slot already
          // occupied by another pawn and visually overlap the wrong token.
          final activeCellTokenKeys = <String>{
            for (final entry in tokensByCell.entries)
              for (final tokenKey in entry.value)
                '${entry.key}|$tokenKey',
          };
          _stableCellTokenOffsets.removeWhere(
            (key, _) => !activeCellTokenKeys.contains(key),
          );

          for (final entry in tokensByCell.entries) {
            if (entry.value.length < 2) continue;
            final used = <Offset>{};
            // Preserve only unique saved slots. Repair any old duplicate slot
            // deterministically before assigning new arrivals.
            for (final tokenKey in entry.value) {
              final mapKey = '${entry.key}|$tokenKey';
              final saved = _stableCellTokenOffsets[mapKey];
              if (saved != null && !used.contains(saved)) {
                used.add(saved);
              } else {
                _stableCellTokenOffsets.remove(mapKey);
              }
            }
            for (final tokenKey in entry.value) {
              final mapKey = '${entry.key}|$tokenKey';
              if (_stableCellTokenOffsets.containsKey(mapKey)) continue;
              final freeSlot = stableSlots.firstWhere(
                (slot) => !used.contains(slot),
                orElse: () => Offset.zero,
              );
              _stableCellTokenOffsets[mapKey] = freeSlot;
              used.add(freeSlot);
            }
          }

          // Render tokens without changing the visual position of stationary pawns.
          for (final color in colorsList) {
            for (var i = 0; i < 4; i++) {
              final position = _gutiPositions[color]![i];
              final cell = _cellForToken(color, position, i);
              final visualCell = _visualTokenCells['$color-$i'] ??
                  Offset(cell[1].toDouble(), cell[0].toDouble());
              final canTap = _isMyTurn &&
                  _hasRolledDice &&
                  color == myColor &&
                  _isGutiMovable(color, i, _diceValue);
              final cellKey = visualCell.dy.round().toString() + '-' +
                  visualCell.dx.round().toString();
              final stack = tokensByCell[cellKey]!;
              final isStacked = stack.length > 1;
              final renderedTokenSize = isStacked
                  ? (cellSize * .40).clamp(12.0, 19.0)
                  : tokenSize;
              final offset = _stableCellTokenOffsets['$cellKey|$color-$i'] ?? Offset.zero;
              final left = (visualCell.dx + .5 + offset.dx) * cellSize - renderedTokenSize / 2;
              final top = (visualCell.dy + .5 + offset.dy) * cellSize - renderedTokenSize / 2;

              visibleTokens.add(
              AnimatedPositioned(
                key: ValueKey<String>('token-$color-$i'),
                duration: const Duration(milliseconds: 55),
                curve: Curves.linear,
                left: left,
                top: top,
                width: renderedTokenSize,
                height: renderedTokenSize,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _onGutiTap(color, i),
                  child: Center(
                    child: AnimatedScale(
                      scale: _celebratingTokenKey == '$color-$i'
                          ? 1.42
                          : (canTap ? 1.22 + .045 * (.5 + .5 * sin(_yardAnimationPhase * 2)) : 1.0),
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutBack,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          if (canTap)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: renderedTokenSize * 1.58,
                              height: renderedTokenSize * 1.58,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF8FFFF0).withOpacity(.20 + .16 * (.5 + .5 * sin(_yardAnimationPhase * 2))),
                                border: Border.all(color: const Color(0xFFBFFFF5), width: 1.8),
                                boxShadow: [
                                  BoxShadow(color: const Color(0xFF00F5C4).withOpacity(.78), blurRadius: 15, spreadRadius: 3),
                                  BoxShadow(color: Colors.white.withOpacity(.62), blurRadius: 5, spreadRadius: 1),
                                ],
                              ),
                            ),
                          _build3DGuti(
                            _colorFor(color),
                            size: renderedTokenSize,
                            enableGlow: canTap || _celebratingTokenKey == '$color-$i',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
        }

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: 225,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 15,
                ),
                itemBuilder: (context, index) {
                  final row = index ~/ 15;
                  final col = index % 15;
                  Color bg = Colors.white;
                  if (row < 6 && col < 6) bg = const Color(0xFFBDEED0);
                  if (row < 6 && col > 8) bg = const Color(0xFFFFE7A3);
                  if (row > 8 && col < 6) bg = const Color(0xFFB9DFFF);
                  if (row > 8 && col > 8) bg = const Color(0xFFFFC1C5);

                  final trackIndex = _trackCells.indexWhere(
                    (point) => point[0] == row && point[1] == col,
                  );
                  // Keep the four entry-safe cells in their matching player colors.
                  const safeCellColors = <int, Color>{
                    0: Color(0xFF20B978), 13: Color(0xFFFFC928),
                    26: Color(0xFFE74747), 39: Color(0xFF268BEA),
                    8: Color(0xFF20B978), 21: Color(0xFFFFC928),
                    34: Color(0xFFE74747), 47: Color(0xFF268BEA),
                  };
                  if (trackIndex >= 0) {
                    // The selected board material changes every ordinary path tile,
                    // not only its corner radius. Safe tiles retain player identity.
                    bg = Color.lerp(const Color(0xFFE7EDF6), _customBoardColor(_customIndex(0)), .48)!;
                    if (safeCellColors.containsKey(trackIndex)) {
                      bg = safeCellColors[trackIndex]!;
                    }
                  }
                  // The selected animated scene subtly washes the complete board surface.
                  if (trackIndex >= 0 && !safeCellColors.containsKey(trackIndex)) {
                    bg = Color.lerp(bg, _customMotionTint(_customIndex(1)), .10)!;
                  }
                  for (final lane in _homeLanes.entries) {
                    if (lane.value.any(
                      (point) => point[0] == row && point[1] == col,
                    )) {
                      bg = _colorFor(lane.key).withOpacity(.28);
                    }
                  }
                  if (row >= 6 && row <= 8 && col >= 6 && col <= 8) {
                    bg = const Color(0xFFFFD66E);
                  }

                  final isHomeArea =
                      (row < 6 && col < 6) ||
                      (row < 6 && col > 8) ||
                      (row > 8 && col < 6) ||
                      (row > 8 && col > 8);
                  final isTrackCell = trackIndex >= 0;
                  final cellAccent = bg;
                  return Container(
                    margin: isHomeArea ? EdgeInsets.zero : const EdgeInsets.all(.45),
                    decoration: BoxDecoration(
                      gradient: isHomeArea
                          ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                              colors: [Color.lerp(bg, Colors.white, .28)!, bg, Color.lerp(bg, Colors.black, .10)!])
                          : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                              colors: [Color.lerp(bg, Colors.white, isTrackCell ? .72 : .25)!, bg,
                                Color.lerp(bg, Colors.black, isTrackCell ? .08 : .12)!]),
                      borderRadius: BorderRadius.circular(isTrackCell ? ([1.0, 2.0, 3.2, 4.5, 1.4, 2.8, 5.0, 1.8, 3.8, 2.4, 4.2, 1.2, 3.0, 5.5, 2.2, 4.8, 1.6, 3.5, 2.6, 4.0][_customIndex(0) % 20]) : 1),
                      border: Border.all(
                        color: isHomeArea ? Colors.transparent : Color.lerp(cellAccent, const Color(0xFF69758A), .35)!,
                        width: isHomeArea ? 0 : .55,
                      ),
                      boxShadow: isTrackCell ? [
                        BoxShadow(color: Colors.black.withOpacity(.13), blurRadius: 2, offset: const Offset(0, 1)),
                        BoxShadow(color: Colors.white.withOpacity(.75), blurRadius: 1, offset: const Offset(-.5, -.5)),
                      ] : const [],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Tiny embossed flowers decorate ordinary white path cells.
                        if (trackIndex >= 0 &&
                            ![0, 8, 13, 21, 26, 34, 39, 47].contains(trackIndex))
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(_customIcon(4),
                                size: cellSize * .34,
                                color: const Color(0xFF8793B0).withOpacity(.42),
                                shadows: const [Shadow(color: Colors.white, blurRadius: 1, offset: Offset(-.6, -.6))]),
                              Icon(_customIcon(4),
                                size: cellSize * .29,
                                color: const Color(0xFFB7A6D8).withOpacity(.92),
                                shadows: const [Shadow(color: Color(0x66504B70), blurRadius: 1.5, offset: Offset(0, 1))]),
                              Container(
                                width: cellSize * .075,
                                height: cellSize * .075,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(colors: [Color(0xFFFFF4B5), Color(0xFFD99B38)]),
                                ),
                              ),
                            ],
                          ),
                        // Entry-safe squares get a larger, player-colored flower medallion.
                        if (trackIndex >= 0 &&
                            [0, 8, 13, 21, 26, 34, 39, 47].contains(trackIndex))
                          Container(
                            width: cellSize * .58,
                            height: cellSize * .58,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFFF4C5), Color(0xFFFFC94B), Color(0xFFB97819)],
                              ),
                              border: Border.all(color: Colors.white.withOpacity(.9), width: 1),
                              boxShadow: const [BoxShadow(color: Color(0x665A3B08), blurRadius: 3, offset: Offset(1, 2))],
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(_customIcon(5),
                                  size: cellSize * .39,
                                  color: Color.lerp(safeCellColors[trackIndex]!, Colors.white, .24)!,
                                  shadows: const [
                                    Shadow(color: Color(0x99000000), blurRadius: 2, offset: Offset(0, 1.5)),
                                    Shadow(color: Color(0x88FFFFFF), blurRadius: 1, offset: Offset(-.7, -.7)),
                                  ],
                                ),
                                Container(
                                  width: cellSize * .10,
                                  height: cellSize * .10,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(colors: [Color(0xFFFFF9D7), Color(0xFFB87919)]),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (row == 7 && col == 7)
                          Container(
                            width: cellSize * 2.2,
                            height: cellSize * 2.2,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const RadialGradient(
                                colors: [Color(0xFFFFF8D9), Color(0xFFFFD66E), Color(0xFFB9771C)],
                              ),
                              border: Border.all(color: Colors.white, width: 1.5),
                              boxShadow: const [BoxShadow(color: Color(0x665A3B08), blurRadius: 8, offset: Offset(1, 3))],
                            ),
                            child: Icon(_customDecorationIcons[_customIndex(6) % _customDecorationIcons.length], color: const Color(0xFF74450C), size: 25),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            _buildAnimatedHomeCorner('green', cellSize),
            _buildAnimatedHomeCorner('yellow', cellSize),
            _buildAnimatedHomeCorner('blue', cellSize),
            _buildAnimatedHomeCorner('red', cellSize),
            ...visibleTokens,
          ],
        );
      },
    ),
    );
  }

  Widget _build3DGuti(Color color, {double size = 24, bool enableGlow = false}) {
    // Glossy 3D pawn: raised head, tapered body, weighted base and contact shadow.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: [0, 4, 8, 12, 16].contains(_customIndex(2) % 20) ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: [0, 4, 8, 12, 16].contains(_customIndex(2) % 20) ? null : BorderRadius.circular(size * ([.18, .24, .12, .38, .30, .08, .44, .15, .26, .34, .10, .40, .20, .32, .06, .36, .22, .48, .14, .28][_customIndex(2) % 20])),
        border: Border.all(
          color: enableGlow ? const Color(0xFFFFFFFF) : Colors.white.withOpacity(.72),
          width: enableGlow ? 2.0 : 1.0,
        ),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(.48), blurRadius: 4, offset: const Offset(1.5, 3)),
          BoxShadow(color: Color.lerp(color, Colors.white, .38)!.withOpacity(.35), blurRadius: 2, offset: const Offset(-1, -1)),
          if (enableGlow) ...[
            const BoxShadow(color: Color(0xFF00F5C4), blurRadius: 14, spreadRadius: 3),
            const BoxShadow(color: Color(0xFFBFFFF5), blurRadius: 5, spreadRadius: 1),
          ],
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(left: size * .12, right: size * .12, bottom: size * .04,
            child: Container(height: size * .22, decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size),
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color.lerp(Colors.white, color, .25)!, color, Color.lerp(color, Colors.black, .42)!]),
              border: Border.all(color: Colors.white.withOpacity(.72), width: .7),
            ))),
          Positioned(left: size * .25, right: size * .25, bottom: size * .16, top: size * .34,
            child: Container(decoration: BoxDecoration(
              borderRadius: BorderRadius.only(topLeft: Radius.circular(size * .38), topRight: Radius.circular(size * .38), bottomLeft: Radius.circular(size * .16), bottomRight: Radius.circular(size * .16)),
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color.lerp(Colors.white, color, .2)!, color, Color.lerp(color, Colors.black, .36)!]),
              border: Border.all(color: Colors.white.withOpacity(.8), width: .7),
            ))),
          Positioned(top: size * .04, left: size * .29, right: size * .29,
            child: Container(height: size * .43, decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(center: const Alignment(-.38, -.48), radius: .9,
                colors: [Colors.white, Color.lerp(Colors.white, color, .18)!, color, Color.lerp(color, Colors.black, .32)!],
                stops: const [0, .22, .62, 1]),
              border: Border.all(color: Colors.white.withOpacity(.95), width: .8),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(.24), blurRadius: 2, offset: const Offset(1, 1))],
            ))),
          Positioned(top: size * .12, left: size * .39,
            child: Container(width: size * .12, height: size * .09,
              decoration: BoxDecoration(color: Colors.white.withOpacity(.9), borderRadius: BorderRadius.circular(size)))),
          Center(child: Icon([Icons.circle, Icons.star_rounded, Icons.diamond_rounded, Icons.shield_rounded, Icons.auto_awesome_rounded, Icons.workspace_premium_rounded, Icons.bolt_rounded, Icons.spa_rounded, Icons.hexagon_rounded, Icons.pets_rounded, Icons.rocket_launch_rounded, Icons.workspace_premium_rounded, Icons.local_florist_rounded, Icons.public_rounded, Icons.settings_rounded, Icons.castle_rounded, Icons.waves_rounded, Icons.local_fire_department_rounded, Icons.explore_rounded, Icons.military_tech_rounded][_customIndex(2) % 20], color: Colors.white.withOpacity(.82), size: size * .27)),
        ],
      ),
    );
  }
}
