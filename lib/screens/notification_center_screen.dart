import 'package:flutter/material.dart';
import '../services/guest_data_service.dart';

class NotificationCenterScreen extends StatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  State<NotificationCenterScreen> createState() => _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends State<NotificationCenterScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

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
