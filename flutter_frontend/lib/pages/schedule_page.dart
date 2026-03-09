import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../widgets/empty_state.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  List<dynamic> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await context.read<ApiService>().getUpcoming(days: 60);
      if (mounted) setState(() { _items = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_items.isEmpty) {
      return const EmptyState(
        message: 'No upcoming haul or launch dates.',
        icon: Icons.calendar_today_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        itemBuilder: (context, index) {
          final item = _items[index];
          final type = item['type'] ?? '';
          final isHaul = type == 'haul';
          return Card(
            child: ListTile(
              leading: Icon(
                isHaul ? Icons.arrow_upward : Icons.arrow_downward,
                color: isHaul ? const Color(0xFFD97706) : const Color(0xFF0369A1),
              ),
              title: Text(item['customer_name'] ?? item['title'] ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w500)),
              subtitle: Text([
                item['date'] ?? '',
                item['boat_name'] ?? '',
              ].where((s) => s.toString().isNotEmpty).join(' | ')),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isHaul ? const Color(0xFFD97706) : const Color(0xFF0369A1))
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isHaul ? 'Haul Out' : 'Launch',
                  style: TextStyle(
                    color: isHaul ? const Color(0xFFD97706) : const Color(0xFF0369A1),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
