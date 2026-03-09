import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../widgets/empty_state.dart';

class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  List<dynamic> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await context.read<ApiService>().listCustomers();
      if (mounted) setState(() { _items = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showForm([Map<String, dynamic>? item]) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => _CustomerForm(item: item),
    );
    if (result == true) _load();
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Customer'),
        content: const Text('Are you sure? This will also remove associated work orders.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await context.read<ApiService>().deleteCustomer(id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      body: _items.isEmpty
          ? EmptyState(
              message: 'No customers yet. Add your first customer.',
              icon: Icons.people_outline,
              action: FilledButton.icon(
                onPressed: () => _showForm(),
                icon: const Icon(Icons.add),
                label: const Text('Add Customer'),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  final c = _items[index];
                  final boatInfo = [
                    c['boat_name'] ?? '',
                    c['boat_make'] ?? '',
                    c['boat_model'] ?? '',
                    if (c['boat_year'] != null && c['boat_year'].toString().isNotEmpty)
                      c['boat_year'].toString(),
                  ].where((s) => s.isNotEmpty).join(' ');
                  return Card(
                    child: ListTile(
                      title: Text(c['name'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        boatInfo.isNotEmpty ? boatInfo : (c['phone'] ?? c['email'] ?? ''),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.edit, size: 20),
                              onPressed: () => _showForm(c)),
                          IconButton(icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                              onPressed: () => _delete(c['id'])),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: _items.isNotEmpty
          ? FloatingActionButton(
              onPressed: () => _showForm(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

class _CustomerForm extends StatefulWidget {
  final Map<String, dynamic>? item;
  const _CustomerForm({this.item});

  @override
  State<_CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends State<_CustomerForm> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _boatNameCtrl = TextEditingController();
  final _boatMakeCtrl = TextEditingController();
  final _boatModelCtrl = TextEditingController();
  final _boatYearCtrl = TextEditingController();
  final _hullTypeCtrl = TextEditingController();
  final _boatLengthCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _error = '';
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final i = widget.item!;
      _nameCtrl.text = i['name'] ?? '';
      _emailCtrl.text = i['email'] ?? '';
      _phoneCtrl.text = i['phone'] ?? '';
      _addressCtrl.text = i['address'] ?? '';
      _boatNameCtrl.text = i['boat_name'] ?? '';
      _boatMakeCtrl.text = i['boat_make'] ?? '';
      _boatModelCtrl.text = i['boat_model'] ?? '';
      _boatYearCtrl.text = (i['boat_year'] ?? '').toString();
      _hullTypeCtrl.text = i['hull_type'] ?? '';
      _boatLengthCtrl.text = (i['boat_length'] ?? '').toString();
      _notesCtrl.text = i['notes'] ?? '';
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() { _saving = true; _error = ''; });
    final data = {
      'name': _nameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'address': _addressCtrl.text.trim(),
      'boat_name': _boatNameCtrl.text.trim(),
      'boat_make': _boatMakeCtrl.text.trim(),
      'boat_model': _boatModelCtrl.text.trim(),
      'boat_year': _boatYearCtrl.text.trim(),
      'hull_type': _hullTypeCtrl.text.trim(),
      'boat_length': _boatLengthCtrl.text.trim(),
      'notes': _notesCtrl.text.trim(),
    };
    try {
      final api = context.read<ApiService>();
      if (_isEditing) {
        await api.updateCustomer(widget.item!['id'], data);
      } else {
        await api.createCustomer(data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Customer' : 'New Customer'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              Text('Contact Info', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Name *')),
              const SizedBox(height: 12),
              TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email'),
                  keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 12),
              TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Phone'),
                  keyboardType: TextInputType.phone),
              const SizedBox(height: 12),
              TextField(controller: _addressCtrl, decoration: const InputDecoration(labelText: 'Address')),
              const SizedBox(height: 20),
              Text('Boat Info', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(controller: _boatNameCtrl, decoration: const InputDecoration(labelText: 'Boat Name')),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(controller: _boatMakeCtrl,
                    decoration: const InputDecoration(labelText: 'Make'))),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: _boatModelCtrl,
                    decoration: const InputDecoration(labelText: 'Model'))),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(controller: _boatYearCtrl,
                    decoration: const InputDecoration(labelText: 'Year'),
                    keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: _boatLengthCtrl,
                    decoration: const InputDecoration(labelText: 'Length (ft)'),
                    keyboardType: TextInputType.number)),
              ]),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _hullTypeCtrl.text.isEmpty ? null : _hullTypeCtrl.text,
                decoration: const InputDecoration(labelText: 'Hull Type'),
                items: const [
                  DropdownMenuItem(value: 'fiberglass', child: Text('Fiberglass')),
                  DropdownMenuItem(value: 'aluminum', child: Text('Aluminum')),
                  DropdownMenuItem(value: 'steel', child: Text('Steel')),
                  DropdownMenuItem(value: 'wood', child: Text('Wood')),
                ],
                onChanged: (v) => _hullTypeCtrl.text = v ?? '',
              ),
              const SizedBox(height: 12),
              TextField(controller: _notesCtrl, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 2),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _saving ? null : _save, child: const Text('Save')),
      ],
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _boatNameCtrl.dispose();
    _boatMakeCtrl.dispose();
    _boatModelCtrl.dispose();
    _boatYearCtrl.dispose();
    _hullTypeCtrl.dispose();
    _boatLengthCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }
}
