import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../services/api_service.dart';
import '../widgets/status_badge.dart';
import '../widgets/empty_state.dart';
import '../widgets/date_field.dart';
import '../models/constants.dart';

class WorkOrdersPage extends StatefulWidget {
  const WorkOrdersPage({super.key});

  @override
  State<WorkOrdersPage> createState() => _WorkOrdersPageState();
}

class _WorkOrdersPageState extends State<WorkOrdersPage> {
  List<dynamic> _items = [];
  List<dynamic> _customers = [];
  bool _loading = true;
  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiService>();
      final results = await Future.wait([
        api.listWorkOrders(status: _statusFilter),
        api.listCustomers(),
      ]);
      if (mounted) {
        setState(() {
          _items = results[0];
          _customers = results[1];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showCreateForm() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => _CreateWorkOrderForm(customers: _customers),
    );
    if (result == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _statusFilter == null,
                    onTap: () {
                      setState(() => _statusFilter = null);
                      _load();
                    },
                  ),
                  ...workOrderStatuses.map((s) => _FilterChip(
                    label: formatStatus(s),
                    selected: _statusFilter == s,
                    onTap: () {
                      setState(() => _statusFilter = s);
                      _load();
                    },
                  )),
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? EmptyState(
                        message: 'No work orders found.',
                        icon: Icons.build_outlined,
                        action: FilledButton.icon(
                          onPressed: _showCreateForm,
                          icon: const Icon(Icons.add),
                          label: const Text('New Work Order'),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final wo = _items[index];
                            final total = wo['estimated_total'] != null
                                ? '\$${(wo['estimated_total'] as num).toStringAsFixed(2)}'
                                : '';
                            return Card(
                              child: ListTile(
                                title: Text(
                                  wo['customer_name'] ?? 'Unknown',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text([
                                  wo['boat_name'] ?? '',
                                  total,
                                ].where((s) => s.isNotEmpty).join(' - ')),
                                trailing: StatusBadge.status(wo['status'] ?? 'estimate'),
                                onTap: () => context.go('/work-orders/${wo['id']}'),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateForm,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: Theme.of(context).primaryColor.withValues(alpha: 0.15),
        checkmarkColor: Theme.of(context).primaryColor,
      ),
    );
  }
}

class _CreateWorkOrderForm extends StatefulWidget {
  final List<dynamic> customers;
  const _CreateWorkOrderForm({required this.customers});

  @override
  State<_CreateWorkOrderForm> createState() => _CreateWorkOrderFormState();
}

class _CreateWorkOrderFormState extends State<_CreateWorkOrderForm> {
  String? _customerId;
  final _notesCtrl = TextEditingController();
  final _haulDateCtrl = TextEditingController();
  final _launchDateCtrl = TextEditingController();
  String _error = '';
  bool _saving = false;

  Future<void> _save() async {
    if (_customerId == null) return;
    setState(() { _saving = true; _error = ''; });
    final data = <String, dynamic>{
      'customer_id': _customerId,
      'notes': _notesCtrl.text.trim(),
    };
    if (_haulDateCtrl.text.isNotEmpty) data['haul_date'] = _haulDateCtrl.text;
    if (_launchDateCtrl.text.isNotEmpty) data['launch_date'] = _launchDateCtrl.text;
    try {
      await context.read<ApiService>().createWorkOrder(data);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Work Order'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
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
              DropdownButtonFormField<String>(
                initialValue: _customerId,
                decoration: const InputDecoration(labelText: 'Customer *'),
                items: widget.customers.map((c) => DropdownMenuItem(
                  value: c['id'] as String?,
                  child: Text(c['name'] ?? ''),
                )).toList(),
                onChanged: (v) => setState(() => _customerId = v),
              ),
              const SizedBox(height: 12),
              DateField(controller: _haulDateCtrl, labelText: 'Haul Date'),
              const SizedBox(height: 12),
              DateField(controller: _launchDateCtrl, labelText: 'Launch Date'),
              const SizedBox(height: 12),
              TextField(controller: _notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                  maxLines: 3),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _saving ? null : _save, child: const Text('Create')),
      ],
    );
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _haulDateCtrl.dispose();
    _launchDateCtrl.dispose();
    super.dispose();
  }
}
