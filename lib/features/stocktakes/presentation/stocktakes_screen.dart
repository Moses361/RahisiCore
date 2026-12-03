import 'package:flutter/material.dart';

import '../data/stocktakes_service.dart';

class StocktakesScreen extends StatefulWidget {
  final StocktakesService service;
  final String businessId;
  final String branchId;

  const StocktakesScreen({
    super.key,
    required this.service,
    required this.businessId,
    required this.branchId,
  });

  @override
  State<StocktakesScreen> createState() => _StocktakesScreenState();
}

class _StocktakesScreenState extends State<StocktakesScreen> {
  List<Map<String, dynamic>> _stocktakes = [];
  Map<String, dynamic>? _selected;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStocktakes();
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _quantity(dynamic value) {
    final number = _number(value);
    return number == number.roundToDouble()
        ? number.toStringAsFixed(0)
        : number.toStringAsFixed(3);
  }

  String _status(dynamic value) {
    return (value?.toString() ?? 'UNKNOWN')
        .replaceAll('_', ' ')
        .toLowerCase()
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }

  void _message(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : null,
      ),
    );
  }

  Future<void> _loadStocktakes({String? selectId}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await widget.service.getStocktakes(widget.businessId);
      if (!mounted) return;

      setState(() {
        _stocktakes = results;
        _loading = false;
      });

      final id = selectId ?? _selected?['id']?.toString();
      if (id != null) {
        final match = results.where((item) => item['id']?.toString() == id);
        if (match.isNotEmpty) {
          await _loadDetails(id);
        } else {
          setState(() => _selected = null);
        }
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _loadDetails(String id) async {
    try {
      final details = await widget.service.getStocktake(
        businessId: widget.businessId,
        stocktakeId: id,
      );
      if (mounted) setState(() => _selected = details);
    } catch (error) {
      _message('Could not load stocktake: $error', error: true);
    }
  }

  Future<void> _createStocktake() async {
    final notesController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final notes = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Start stocktake'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: notesController,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              hintText: 'e.g. Monthly physical stock count',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, notesController.text.trim());
              }
            },
            child: const Text('Start'),
          ),
        ],
      ),
    );

    notesController.dispose();
    if (notes == null) return;

    setState(() => _saving = true);
    try {
      final created = await widget.service.createStocktake(
        businessId: widget.businessId,
        branchId: widget.branchId,
        notes: notes,
      );
      final id = created['id']?.toString();
      _message('Stocktake started successfully.');
      await _loadStocktakes(selectId: id);
    } catch (error) {
      _message('Could not start stocktake: $error', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _countItem(Map<String, dynamic> item) async {
    final controller = TextEditingController(
      text: item['countedQuantity'] == null
          ? ''
          : _quantity(item['countedQuantity']),
    );
    final formKey = GlobalKey<FormState>();

    final value = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item['product']?['name']?.toString() ?? 'Count product'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Physical quantity counted',
              hintText: 'Enter the quantity on hand',
            ),
            validator: (text) {
              final number = double.tryParse(text?.trim() ?? '');
              if (number == null || number < 0) {
                return 'Enter a valid quantity (zero or more)';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(
                  dialogContext,
                  double.parse(controller.text.trim()),
                );
              }
            },
            child: const Text('Save count'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (value == null || _selected == null) return;

    final stocktakeId = _selected!['id'].toString();
    setState(() => _saving = true);

    try {
      await widget.service.recordCount(
        businessId: widget.businessId,
        stocktakeId: stocktakeId,
        itemId: item['id'].toString(),
        countedQuantity: value,
      );
      _message('Count saved.');
      await _loadStocktakes(selectId: stocktakeId);
    } catch (error) {
      _message('Could not save count: $error', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _completeStocktake() async {
    final selected = _selected;
    if (selected == null) return;

    final items = (selected['items'] as List? ?? []);
    final uncounted = items
        .where((item) => (item as Map)['countedQuantity'] == null)
        .length;

    if (uncounted > 0) {
      _message('Count all $uncounted remaining products first.', error: true);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Complete stocktake?'),
        content: const Text(
          'This will reconcile the recorded counts against current inventory '
          'and create stock adjustment movements. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not yet'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Complete stocktake'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final id = selected['id'].toString();
    setState(() => _saving = true);
    try {
      await widget.service.completeStocktake(
        businessId: widget.businessId,
        stocktakeId: id,
      );
      _message('Stocktake completed and inventory reconciled.');
      await _loadStocktakes(selectId: id);
    } catch (error) {
      _message('Could not complete stocktake: $error', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancelStocktake() async {
    final selected = _selected;
    if (selected == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel stocktake?'),
        content: const Text(
          'This stocktake will be cancelled. No inventory adjustments '
          'will be applied.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel stocktake'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final id = selected['id'].toString();
    setState(() => _saving = true);
    try {
      await widget.service.cancelStocktake(
        businessId: widget.businessId,
        stocktakeId: id,
      );
      _message('Stocktake cancelled.');
      await _loadStocktakes(selectId: id);
    } catch (error) {
      _message('Could not cancel stocktake: $error', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final items = (selected?['items'] as List? ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final inProgress = selected?['status'] == 'IN_PROGRESS';
    final counted = items
        .where((item) => item['countedQuantity'] != null)
        .length;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadStocktakes,
        child: _loading && _stocktakes.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _stocktakes.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Icon(Icons.error_outline, size: 40),
                  const SizedBox(height: 12),
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Center(
                    child: OutlinedButton(
                      onPressed: _loadStocktakes,
                      child: const Text('Try again'),
                    ),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Stocktakes',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _saving ? null : _createStocktake,
                        icon: const Icon(Icons.add),
                        label: const Text('Start'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Count physical stock and reconcile inventory.',
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 18),
                  if (_stocktakes.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(Icons.fact_check_outlined, size: 42),
                            SizedBox(height: 10),
                            Text('No stocktakes yet'),
                            SizedBox(height: 4),
                            Text(
                              'Start a stocktake to count your products.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    const Text(
                      'Stocktake history',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ..._stocktakes.map((stocktake) {
                      final isSelected = stocktake['id'] == selected?['id'];
                      return Card(
                        child: ListTile(
                          selected: isSelected,
                          leading: const Icon(Icons.fact_check_outlined),
                          title: Text(
                            _status(stocktake['status']),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            stocktake['startedAt']?.toString() ?? '',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _loadDetails(stocktake['id'].toString()),
                        ),
                      );
                    }),
                  ],
                  if (selected != null) ...[
                    const SizedBox(height: 20),
                    const Divider(),
                    Text(
                      'Selected stocktake',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Status: ${_status(selected['status'])}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    if (selected['notes'] != null &&
                        selected['notes'].toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('Notes: ${selected['notes']}'),
                      ),
                    const SizedBox(height: 12),
                    if (inProgress) ...[
                      LinearProgressIndicator(
                        value: items.isEmpty ? 0 : counted / items.length,
                      ),
                      const SizedBox(height: 6),
                      Text('$counted of ${items.length} products counted'),
                      const SizedBox(height: 10),
                    ],
                    if (items.isEmpty)
                      const Text('No products were included in this count.')
                    else
                      ...items.map((item) {
                        final product = item['product'] as Map? ?? {};
                        final countedValue = item['countedQuantity'];
                        final variance = item['variance'];
                        final hasCount = countedValue != null;

                        return Card(
                          child: ListTile(
                            title: Text(
                              product['name']?.toString() ?? 'Product',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Expected at start: ${_quantity(item['expectedQuantity'])}',
                                ),
                                Text(
                                  hasCount
                                      ? 'Counted: ${_quantity(countedValue)}'
                                      : 'Not counted yet',
                                ),
                                if (hasCount)
                                  Text(
                                    'Variance: ${_number(variance) > 0 ? '+' : ''}${_quantity(variance)}',
                                    style: TextStyle(
                                      color: _number(variance) == 0
                                          ? Colors.green.shade700
                                          : Colors.orange.shade800,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                            trailing: inProgress
                                ? IconButton(
                                    tooltip: 'Record physical count',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: _saving
                                        ? null
                                        : () => _countItem(item),
                                  )
                                : Icon(
                                    hasCount
                                        ? Icons.check_circle_outline
                                        : Icons.remove_circle_outline,
                                  ),
                          ),
                        );
                      }),
                    if (inProgress) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _saving ? null : _completeStocktake,
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Complete stocktake'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _cancelStocktake,
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text('Cancel stocktake'),
                      ),
                    ],
                    if (_saving)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                  ],
                ],
              ),
      ),
    );
  }
}
