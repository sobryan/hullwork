import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../widgets/status_badge.dart';
import '../models/constants.dart';

class WorkOrderDetailPage extends StatefulWidget {
  final String id;
  const WorkOrderDetailPage({super.key, required this.id});

  @override
  State<WorkOrderDetailPage> createState() => _WorkOrderDetailPageState();
}

class _WorkOrderDetailPageState extends State<WorkOrderDetailPage> {
  Map<String, dynamic>? _workOrder;
  bool _loading = true;
  bool _assessing = false;
  List<dynamic> _photos = [];
  Map<String, dynamic>? _lastAssessment;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiService>();
      final results = await Future.wait([
        api.getWorkOrder(widget.id),
        api.listPhotos(widget.id),
      ]);
      if (mounted) {
        setState(() {
          _workOrder = results[0] as Map<String, dynamic>;
          _photos = results[1] as List;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<dynamic> get _lines => List<dynamic>.from(_workOrder?['lines'] ?? []);

  double get _total {
    double sum = 0;
    for (final line in _lines) {
      final qty = (line['quantity'] as num?)?.toDouble() ?? 1;
      final rate = (line['unit_price'] as num?)?.toDouble() ?? 0;
      sum += qty * rate;
    }
    return sum;
  }

  Future<void> _updateStatus(String status) async {
    await context.read<ApiService>().updateWorkOrder(widget.id, {'status': status});
    _load();
  }

  String? _nextStatus(String current) {
    const flow = ['estimate', 'approved', 'in_progress', 'completed', 'invoiced'];
    final idx = flow.indexOf(current);
    if (idx >= 0 && idx < flow.length - 1) return flow[idx + 1];
    return null;
  }

  Future<void> _addLine() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => _LineItemForm(workOrderId: widget.id),
    );
    if (result == true) _load();
  }

  Future<void> _editLine(Map<String, dynamic> line) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => _LineItemForm(workOrderId: widget.id, line: line),
    );
    if (result == true) _load();
  }

  Future<void> _deleteLine(String lineId) async {
    await context.read<ApiService>().deleteWorkOrderLine(widget.id, lineId);
    _load();
  }

  Future<void> _assessPhoto() async {
    final picker = ImagePicker();
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Assess Damage'),
        content: const Text('Choose photo source:'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, ImageSource.camera),
            icon: const Icon(Icons.camera_alt),
            label: const Text('Camera'),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
            icon: const Icon(Icons.photo_library),
            label: const Text('Gallery'),
          ),
        ],
      ),
    );
    if (source == null) return;

    final image = await picker.pickImage(source: source, maxWidth: 1920);
    if (image == null) return;

    setState(() => _assessing = true);
    try {
      final result = await context.read<ApiService>().assessPhoto(widget.id, image.path);
      setState(() {
        _lastAssessment = result;
        _assessing = false;
      });
      _load();
    } catch (e) {
      if (mounted) {
        setState(() => _assessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Assessment error: ${e.toString().replaceFirst("Exception: ", "")}')),
        );
      }
    }
  }

  Future<void> _approveAssessmentLine(Map<String, dynamic> suggestion) async {
    await context.read<ApiService>().addWorkOrderLine(widget.id, {
      'description': suggestion['description'] ?? suggestion['repair'] ?? '',
      'category': suggestion['category'] ?? 'general',
      'quantity': 1,
      'unit_price': suggestion['estimated_cost'] ?? 0,
      'severity': suggestion['severity'] ?? 'moderate',
    });
    _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Line item added from assessment')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_workOrder == null) return const Center(child: Text('Work order not found'));

    final status = _workOrder!['status'] ?? 'estimate';
    final next = _nextStatus(status);
    final lines = _lines;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/work-orders'),
        ),
        title: Text(_workOrder!['customer_name'] ?? 'Work Order'),
        actions: [
          if (next != null)
            TextButton(
              onPressed: () => _updateStatus(next),
              child: Text(formatStatus(next),
                  style: const TextStyle(color: Colors.white)),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addLine,
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header
            Row(children: [
              StatusBadge.status(status),
              const SizedBox(width: 12),
              if (_workOrder!['boat_name'] != null)
                Expanded(
                  child: Text(_workOrder!['boat_name'],
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                ),
            ]),
            const SizedBox(height: 12),

            // Dates row
            if (_workOrder!['haul_date'] != null || _workOrder!['launch_date'] != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  if (_workOrder!['haul_date'] != null) ...[
                    const Icon(Icons.arrow_upward, size: 16, color: Color(0xFF6B7280)),
                    const SizedBox(width: 4),
                    Text('Haul: ${_workOrder!['haul_date']}',
                        style: const TextStyle(color: Color(0xFF6B7280), fontSize: 14)),
                    const SizedBox(width: 16),
                  ],
                  if (_workOrder!['launch_date'] != null) ...[
                    const Icon(Icons.arrow_downward, size: 16, color: Color(0xFF6B7280)),
                    const SizedBox(width: 4),
                    Text('Launch: ${_workOrder!['launch_date']}',
                        style: const TextStyle(color: Color(0xFF6B7280), fontSize: 14)),
                  ],
                ]),
              ),

            // Notes
            if (_workOrder!['notes'] != null && _workOrder!['notes'].toString().isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_workOrder!['notes'],
                      style: TextStyle(color: Colors.grey[700])),
                ),
              ),
            const SizedBox(height: 16),

            // Totals
            Row(children: [
              _MiniStat('Lines', '${lines.length}', const Color(0xFF2563EB)),
              const SizedBox(width: 12),
              _MiniStat('Total', '\$${_total.toStringAsFixed(2)}', const Color(0xFF16A34A)),
            ]),
            const SizedBox(height: 16),

            // Line Items
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Line Items (${lines.length})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                TextButton.icon(
                  onPressed: _addLine,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...lines.map((line) {
              final qty = (line['quantity'] as num?)?.toDouble() ?? 1;
              final price = (line['unit_price'] as num?)?.toDouble() ?? 0;
              return Card(
                child: ListTile(
                  title: Text(line['description'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: Text([
                    if (line['category'] != null) formatCategory(line['category']),
                    '${qty.toStringAsFixed(0)} x \$${price.toStringAsFixed(2)}',
                    '\$${(qty * price).toStringAsFixed(2)}',
                  ].join(' | ')),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (line['severity'] != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: StatusBadge.severity(line['severity']),
                        ),
                      IconButton(icon: const Icon(Icons.edit, size: 20),
                          onPressed: () => _editLine(Map<String, dynamic>.from(line))),
                      IconButton(icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                          onPressed: () => _deleteLine(line['id'])),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 24),

            // Photos & AI Assessment
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Photos & AI Assessment',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                FilledButton.icon(
                  onPressed: _assessing ? null : _assessPhoto,
                  icon: _assessing
                      ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.camera_alt, size: 18),
                  label: Text(_assessing ? 'Analyzing...' : 'Assess Damage'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_photos.isNotEmpty)
              SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _photos.length,
                  itemBuilder: (context, index) {
                    final photo = _photos[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: photo['url'] != null
                            ? Image.network(photo['url'], width: 100, height: 100, fit: BoxFit.cover)
                            : Container(
                                width: 100, height: 100,
                                color: Colors.grey[200],
                                child: const Icon(Icons.image, color: Colors.grey),
                              ),
                      ),
                    );
                  },
                ),
              ),

            // AI Assessment Results
            if (_lastAssessment != null) ...[
              const SizedBox(height: 16),
              const Text('AI Suggestions',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ..._buildAssessmentCards(),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildAssessmentCards() {
    final suggestions = _lastAssessment!['suggestions'] as List<dynamic>? ??
        _lastAssessment!['repairs'] as List<dynamic>? ??
        [];
    if (suggestions.isEmpty) {
      return [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              _lastAssessment!['summary'] ?? 'No damage detected.',
              style: const TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
        ),
      ];
    }
    return suggestions.map<Widget>((s) {
      final sug = Map<String, dynamic>.from(s);
      return Card(
        color: const Color(0xFFF0F9FF),
        child: ListTile(
          leading: Icon(Icons.auto_fix_high, color: Theme.of(context).primaryColor),
          title: Text(sug['description'] ?? sug['repair'] ?? '',
              style: const TextStyle(fontWeight: FontWeight.w500)),
          subtitle: Text([
            if (sug['category'] != null) formatCategory(sug['category']),
            if (sug['severity'] != null) 'Severity: ${formatStatus(sug['severity'])}',
            if (sug['estimated_cost'] != null) '\$${(sug['estimated_cost'] as num).toStringAsFixed(2)}',
          ].join(' | ')),
          trailing: IconButton(
            icon: const Icon(Icons.add_circle, color: Color(0xFF16A34A)),
            tooltip: 'Add as line item',
            onPressed: () => _approveAssessmentLine(sug),
          ),
        ),
      );
    }).toList();
  }
}

class _LineItemForm extends StatefulWidget {
  final String workOrderId;
  final Map<String, dynamic>? line;
  const _LineItemForm({required this.workOrderId, this.line});

  @override
  State<_LineItemForm> createState() => _LineItemFormState();
}

class _LineItemFormState extends State<_LineItemForm> {
  final _descCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _priceCtrl = TextEditingController();
  String _category = 'general';
  String _severity = 'moderate';
  String _error = '';
  bool _saving = false;

  bool get _isEditing => widget.line != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final l = widget.line!;
      _descCtrl.text = l['description'] ?? '';
      _qtyCtrl.text = (l['quantity'] ?? 1).toString();
      _priceCtrl.text = (l['unit_price'] ?? '').toString();
      _category = l['category'] ?? 'general';
      _severity = l['severity'] ?? 'moderate';
    }
  }

  Future<void> _save() async {
    if (_descCtrl.text.trim().isEmpty) return;
    setState(() { _saving = true; _error = ''; });
    final data = {
      'description': _descCtrl.text.trim(),
      'quantity': double.tryParse(_qtyCtrl.text.trim()) ?? 1,
      'unit_price': double.tryParse(_priceCtrl.text.trim()) ?? 0,
      'category': _category,
      'severity': _severity,
    };
    try {
      final api = context.read<ApiService>();
      if (_isEditing) {
        await api.updateWorkOrderLine(widget.workOrderId, widget.line!['id'], data);
      } else {
        await api.addWorkOrderLine(widget.workOrderId, data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Line Item' : 'Add Line Item'),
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
            TextField(controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'Description *')),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: workCategories.map((c) => DropdownMenuItem(
                value: c, child: Text(formatCategory(c)),
              )).toList(),
              onChanged: (v) => setState(() => _category = v ?? 'general'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _severity,
              decoration: const InputDecoration(labelText: 'Severity'),
              items: damageSeverities.map((s) => DropdownMenuItem(
                value: s, child: Text(formatStatus(s)),
              )).toList(),
              onChanged: (v) => setState(() => _severity = v ?? 'moderate'),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _qtyCtrl,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  keyboardType: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _priceCtrl,
                  decoration: const InputDecoration(labelText: 'Unit Price (\$)'),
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
    _descCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(children: [
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          ]),
        ),
      ),
    );
  }
}
