import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../services/api_service.dart';
import '../widgets/status_badge.dart';


class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _activeWorkOrders = 0;
  int _baysOccupied = 0;
  int _upcomingHauls = 0;
  int _totalEstimates = 0;
  List<dynamic> _recentWorkOrders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<ApiService>();
    try {
      final results = await Future.wait([
        api.listWorkOrders(),
        api.listBays(),
        api.getUpcoming(days: 30),
      ]);
      if (!mounted) return;
      final workOrders = results[0];
      final bays = results[1];
      final upcoming = results[2];
      final active = workOrders.where((wo) =>
          wo['status'] == 'approved' || wo['status'] == 'in_progress').toList();
      final estimates = workOrders.where((wo) => wo['status'] == 'estimate').toList();
      final occupied = bays.where((b) => b['status'] == 'occupied').toList();
      setState(() {
        _activeWorkOrders = active.length;
        _baysOccupied = occupied.length;
        _upcomingHauls = upcoming.length;
        _totalEstimates = estimates.length;
        _recentWorkOrders = workOrders.take(5).toList();
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Dashboard', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 20),
          _buildStatsRow(),
          const SizedBox(height: 24),
          _buildSection(
            'Recent Work Orders',
            _recentWorkOrders.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text('No work orders yet',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF9CA3AF))),
                    ),
                  )
                : Column(
                    children: _recentWorkOrders.map((wo) => ListTile(
                      title: Text(
                        wo['customer_name'] ?? 'Unknown Customer',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        [
                          wo['boat_name'] ?? '',
                          if (wo['estimated_total'] != null)
                            '\$${(wo['estimated_total'] as num).toStringAsFixed(2)}',
                        ].where((s) => s.isNotEmpty).join(' - '),
                        style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                      ),
                      trailing: StatusBadge.status(wo['status'] ?? 'estimate'),
                      onTap: () => context.go('/work-orders/${wo['id']}'),
                    )).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return GridView.count(
      crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _StatCard('Active Orders', '$_activeWorkOrders',
            Icons.build, const Color(0xFF0369A1)),
        _StatCard('Bays Occupied', '$_baysOccupied',
            Icons.grid_view, const Color(0xFFDC2626)),
        _StatCard('Upcoming Hauls', '$_upcomingHauls',
            Icons.calendar_today, const Color(0xFFD97706)),
        _StatCard('Estimates', '$_totalEstimates',
            Icons.request_quote, const Color(0xFF7C3AED)),
      ],
    );
  }

  Widget _buildSection(String title, Widget content) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          content,
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 8),
                Text(value,
                    style: TextStyle(
                        fontSize: 28, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
            const SizedBox(height: 6),
            Text(label,
                style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
