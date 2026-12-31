import 'dart:async';
import 'package:flutter/material.dart';
import '../services/guest_data_service.dart';
import '../services/socket_service.dart';
import 'ludo_screen.dart';

class NotificationCenterScreen extends StatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  State<NotificationCenterScreen> createState() => _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends State<NotificationCenterScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _reconnecting = false;
  final SocketService _socketService = SocketService();
  Timer? _reconnectTimeout;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await GuestDataService.loadNotifications();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _reconnect(Map<String, dynamic> actionData) async {
    if (_reconnecting) return;
    final roomCode = actionData['roomCode']?.toString() ?? '';
    final userId = actionData['userId']?.toString() ?? '';
    if (roomCode.isEmpty || userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('এই নোটিফিকেশনে রুমে ফেরার তথ্য নেই।')),
      );
      return;
    }
    setState(() => _reconnecting = true);
    var navigated = false;
    _reconnectTimeout?.cancel();
    _reconnectTimeout = Timer(const Duration(seconds: 18), () {
      if (!mounted || navigated) return;
      setState(() => _reconnecting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('রুমে পুনরায় সংযোগ করা যায়নি। রুমটি চালু আছে কি না পরীক্ষা করুন।')),
      );
    });
    _socketService.connectToServer(
      userId: userId,
      onRoomUpdated: (code, players, totalPlayers) {
        if (!mounted || navigated || code != roomCode) return;
        navigated = true;
        _reconnectTimeout?.cancel();
        setState(() => _reconnecting = false);
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => LudoScreen(
            userId: userId,
            roomCode: roomCode,
            totalPlayers: (actionData['totalPlayers'] as num?)?.toInt() ?? totalPlayers,
            allPlayers: players,
            preferredColor: actionData['preferredColor']?.toString() ?? 'blue',
            boardTheme: actionData['boardTheme']?.toString() ?? 'royal',
          ),
        ));
      },
      onTurnUpdate: (_, __) {},
      onPlayerMoved: (_, __, ___, ____) {},
      onGameStatus: (message) {
        if (!mounted || navigated || message.isEmpty) return;
        _reconnectTimeout?.cancel();
        setState(() => _reconnecting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      },
      onDiceRolled: (_, __) {},
      onStateSnapshot: (_) {},
    );
    _socketService.joinRoom(
      userId,
      roomCode,
      preferredColor: actionData['preferredColor']?.toString() ?? 'blue',
    );
  }

  @override
  void dispose() {
    _reconnectTimeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1026),
      appBar: AppBar(
        title: const Text('নোটিফিকেশন'),
        backgroundColor: const Color(0xFF17183B),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'সব মুছুন',
            onPressed: _items.isEmpty ? null : () async {
              await GuestDataService.clearNotifications();
              if (mounted) setState(() => _items = []);
            },
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(
                  child: Text('এখনো কোনো নোটিফিকেশন নেই।',
                      style: TextStyle(color: Colors.white70)),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 9),
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    final time = DateTime.tryParse(item['time']?.toString() ?? '');
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF202344),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: const Color(0xFF514B83)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.notifications_active_rounded,
                              color: Color(0xFFFFD77A)),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['message']?.toString() ?? '',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600)),
                                if (time != null) ...[
                                  const SizedBox(height: 5),
                                  Text(
                                    '${time.toLocal()}',
                                    style: const TextStyle(
                                        color: Colors.white54, fontSize: 11),
                                  ),
                                ],
                                if (item['actionData'] is Map &&
                                    (item['actionData'] as Map)['type'] == 'reconnect_room') ...[
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: FilledButton.icon(
                                      onPressed: _reconnecting
                                          ? null
                                          : () => _reconnect(Map<String, dynamic>.from(item['actionData'] as Map)),
                                      icon: _reconnecting
                                          ? const SizedBox(width: 16, height: 16,
                                              child: CircularProgressIndicator(strokeWidth: 2))
                                          : const Icon(Icons.wifi_find_rounded),
                                      label: Text(_reconnecting ? 'সংযোগ হচ্ছে…' : 'রুমে আবার কানেক্ট করুন'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
