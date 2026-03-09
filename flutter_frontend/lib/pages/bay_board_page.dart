import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../widgets/status_badge.dart';
import '../widgets/empty_state.dart';
import '../models/constants.dart';

class BayBoardPage extends StatefulWidget {
  const BayBoardPage({super.key});

  @override
  State<BayBoardPage> createState() => _BayBoardPageState();
}

class _BayBoardPageState extends State<BayBoardPage> {
  List<dynamic> _bays = [];
  List<dynamic> _workOrders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiService>();
      final results = await Future.wait([
        api.listBays(),
        api.listWorkOrders(),
      ]);
      if (mounted) {
        setState(() {
          _bays = results[0];
          _workOrders = results[1];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showCreateBay() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => _BayForm(),
    );
    if (result == true) _load();
  }

  Future<void> _assignWorkOrder(Map<String, dynamic> bay) async {
    final unassigned = _workOrders.where((wo) =>
        wo['status'] != 'completed' && wo['status'] != 'invoiced').toList();

    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(bay['status'] == 'occupied' ? 'Unassign Bay' : 'Assign Work Order'),
        content: bay['status'] == 'occupied'
            ? const Text('Unassign the current work order from this bay?')
            : SizedBox(
                width: 300,
                child: unassigned.isEmpty
                    ? const Text('No active work orders to assign.')
                    : ListView(
                        shrinkWrap: true,
                        children: unassigned.map((wo) => ListTile(
                          title: Text(wo['customer_name'] ?? ''),
                          subtitle: Text(wo['boat_name'] ?? ''),
                          onTap: () => Navigator.pop(ctx, wo['id'] as String?),
                        )).toList(),
                      ),
              ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          if (bay['status'] == 'occupied')
            FilledButton(
              onPressed: () => Navigator.pop(ctx, '__unassign__'),
              child: const Text('Unassign'),
            ),
        ],
      ),
    );

    if (selected == null) return;
    final api = context.read<ApiService>();
    if (selected == '__unassign__') {
      await api.updateBay(bay['id'], {
        'status': 'available',
        'work_order_id': null,
      });
    } else {
      await api.updateBay(bay['id'], {
        'status': 'occupied',
        'work_order_id': selected,
      });
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      body: _bays.isEmpty
          ? EmptyState(
              message: 'No bays configured. Add your first bay.',
              icon: Icons.grid_view_outlined,
              action: FilledButton.icon(
                onPressed: _showCreateBay,
                icon: const Icon(Icons.add),
                label: const Text('Add Bay'),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: MediaQuery.of(context).size.width > 900
                        ? 4
                        : MediaQuery.of(context).size.width > 600
                            ? 3
                            : 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: _bays.length,
                  itemBuilder: (context, index) {
                    final bay = _bays[index];
                    final isOccupied = bay['status'] == 'occupied';
                    final woName = bay['work_order_customer'] ?? bay['customer_name'] ?? '';
                    final boatName = bay['boat_name'] ?? '';
                    return Card(
                      color: isOccupied ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDF4),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _assignWorkOrder(Map<String, dynamic>.from(bay)),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(bay['name'] ?? 'Bay',
                                        style: const TextStyle(
                                            fontSize: 16, fontWeight: FontWeight.w600),
                                        overflow: TextOverflow.ellipsis),
                                  ),
                                  StatusBadge.status(bay['status'] ?? 'available'),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(formatCategory(bay['bay_type'] ?? 'bay'),
                                  style: const TextStyle(
                                      fontSize: 13, color: Color(0xFF6B7280))),
                              const Spacer(),
                              if (isOccupied && woName.isNotEmpty)
                                Text(woName,
                                    style: const TextStyle(
                                        fontSize: 14, fontWeight: FontWeight.w500),
                                    overflow: TextOverflow.ellipsis),
                              if (isOccupied && boatName.isNotEmpty)
                                Text(boatName,
                                    style: const TextStyle(
                                        fontSize: 13, color: Color(0xFF6B7280)),
                                    overflow: TextOverflow.ellipsis),
                              if (!isOccupied)
                                const Text('Tap to assign',
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF9CA3AF),
                                        fontStyle: FontStyle.italic)),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateBay,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _BayForm extends StatefulWidget {
  @override
  State<_BayForm> createState() => _BayFormState();
}

class _BayFormState extends State<_BayForm> {
  final _nameCtrl = TextEditingController();
  String _bayType = 'bay';
  String _error = '';
  bool _saving = false;

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() { _saving = true; _error = ''; });
    try {
      await context.read<ApiService>().createBay({
        'name': _nameCtrl.text.trim(),
        'bay_type': _bayType,
        'status': 'available',
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Bay'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)),
              child: Text(_error, style: const TextStyle(color: Colors.red, fontSize: 13)),
            ),
          TextField(controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Bay Name *')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _bayType,
            decoration: const InputDecoration(labelText: 'Type'),
            items: bayTypes.map((t) => DropdownMenuItem(
              value: t, child: Text(formatCategory(t)),
            )).toList(),
            onChanged: (v) => setState(() => _bayType = v ?? 'bay'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _saving ? null : _save, child: const Text('Create')),
      ],
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }
}
