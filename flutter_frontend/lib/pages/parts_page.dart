import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../widgets/empty_state.dart';

class PartsPage extends StatefulWidget {
  const PartsPage({super.key});

  @override
  State<PartsPage> createState() => _PartsPageState();
}

class _PartsPageState extends State<PartsPage> {
  List<dynamic> _items = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await context.read<ApiService>().listParts(
          search: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim());
      if (mounted) setState(() { _items = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showForm([Map<String, dynamic>? item]) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PartForm(item: item),
    );
    if (result == true) _load();
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Part'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await context.read<ApiService>().deletePart(id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search parts...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: () {
                          _searchCtrl.clear();
                          _load();
                        },
                      )
                    : null,
              ),
              onSubmitted: (_) => _load(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? EmptyState(
                        message: 'No parts found.',
                        icon: Icons.inventory_2_outlined,
                        action: FilledButton.icon(
                          onPressed: () => _showForm(),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Part'),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final p = _items[index];
                            final cost = p['cost'] != null
                                ? '\$${(p['cost'] as num).toStringAsFixed(2)}'
                                : '';
                            final qty = p['quantity'] != null
                                ? 'Qty: ${p['quantity']}'
                                : '';
                            return Card(
                              child: ListTile(
                                title: Text(p['name'] ?? '',
                                    style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text([
                                  p['part_number'] ?? '',
                                  p['supplier'] ?? '',
                                  cost,
                                  qty,
                                ].where((s) => s.isNotEmpty).join(' | ')),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(icon: const Icon(Icons.edit, size: 20),
                                        onPressed: () => _showForm(p)),
                                    IconButton(
                                        icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                                        onPressed: () => _delete(p['id'])),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(),
        child: const Icon(Icons.add),
      ),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }
}

class _PartForm extends StatefulWidget {
  final Map<String, dynamic>? item;
  const _PartForm({this.item});

  @override
  State<_PartForm> createState() => _PartFormState();
}

class _PartFormState extends State<_PartForm> {
  final _nameCtrl = TextEditingController();
  final _partNumberCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController();
  String _error = '';
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final i = widget.item!;
      _nameCtrl.text = i['name'] ?? '';
      _partNumberCtrl.text = i['part_number'] ?? '';
      _supplierCtrl.text = i['supplier'] ?? '';
      _categoryCtrl.text = i['category'] ?? '';
      _costCtrl.text = (i['cost'] ?? '').toString();
      _quantityCtrl.text = (i['quantity'] ?? '').toString();
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() { _saving = true; _error = ''; });
    final data = {
      'name': _nameCtrl.text.trim(),
      'part_number': _partNumberCtrl.text.trim(),
      'supplier': _supplierCtrl.text.trim(),
      'category': _categoryCtrl.text.trim(),
      'cost': double.tryParse(_costCtrl.text.trim()),
      'quantity': int.tryParse(_quantityCtrl.text.trim()),
    };
    try {
      final api = context.read<ApiService>();
      if (_isEditing) {
        await api.updatePart(widget.item!['id'], data);
      } else {
        await api.createPart(data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Part' : 'New Part'),
      content: SingleChildScrollView(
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
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Part Name *')),
            const SizedBox(height: 12),
            TextField(controller: _partNumberCtrl, decoration: const InputDecoration(labelText: 'Part Number')),
            const SizedBox(height: 12),
            TextField(controller: _supplierCtrl, decoration: const InputDecoration(labelText: 'Supplier')),
            const SizedBox(height: 12),
            TextField(controller: _categoryCtrl, decoration: const InputDecoration(labelText: 'Category')),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _costCtrl,
                  decoration: const InputDecoration(labelText: 'Cost (\$)'),
                  keyboardType: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _quantityCtrl,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  keyboardType: TextInputType.number)),
            ]),
          ],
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
    _partNumberCtrl.dispose();
    _supplierCtrl.dispose();
    _categoryCtrl.dispose();
    _costCtrl.dispose();
    _quantityCtrl.dispose();
    super.dispose();
  }
}
