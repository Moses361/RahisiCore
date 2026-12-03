import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../businesses/data/businesses_service.dart';
import '../../products/data/products_service.dart';
import '../data/stock_transfers_service.dart';

class StockTransfersScreen extends StatefulWidget {
  final StockTransfersService service;
  final BusinessesService businessesService;
  final ProductsService productsService;
  final String businessId;
  final String currentBranchId;

  const StockTransfersScreen({
    super.key,
    required this.service,
    required this.businessesService,
    required this.productsService,
    required this.businessId,
    required this.currentBranchId,
  });

  @override
  State<StockTransfersScreen> createState() => _StockTransfersScreenState();
}

class _StockTransfersScreenState extends State<StockTransfersScreen> {
  List<Map<String, dynamic>> transfers = [];
  List<Map<String, dynamic>> branches = [];
  List<Map<String, dynamic>> products = [];

  bool loading = true;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final results = await Future.wait([
        widget.service.getTransfers(businessId: widget.businessId),
        widget.businessesService.getBranches(widget.businessId),
        widget.productsService.getProducts(widget.businessId),
      ]);

      if (!mounted) return;

      setState(() {
        transfers = results[0];
        branches = results[1];
        products = results[2];
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = _errorMessage(e);
        loading = false;
      });
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
    }
    return 'Something went wrong. Please try again.';
  }

  Future<void> _createTransfer() async {
    if (branches.length < 2 || products.isEmpty) {
      _message('You need at least two branches and one product.');
      return;
    }

    String? fromId = branches.any(
      (b) => b['id'].toString() == widget.currentBranchId,
    ) ? widget.currentBranchId : branches.first['id'].toString();

    String? toId = branches.firstWhere(
      (b) => b['id'].toString() != fromId,
    )['id'].toString();

    String? productId = products.first['id'].toString();
    final quantityController = TextEditingController(text: '1');
    final notesController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create stock transfer'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: fromId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'From branch',
                  ),
                  items: branches.map((branch) {
                    return DropdownMenuItem(
                      value: branch['id'].toString(),
                      child: Text(branch['name']?.toString() ?? 'Branch'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      fromId = value;
                      if (toId == fromId) {
                        toId = branches.firstWhere(
                          (b) => b['id'].toString() != fromId,
                        )['id'].toString();
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: toId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'To branch',
                  ),
                  items: branches.where(
                    (b) => b['id'].toString() != fromId,
                  ).map((branch) {
                    return DropdownMenuItem(
                      value: branch['id'].toString(),
                      child: Text(branch['name']?.toString() ?? 'Branch'),
                    );
                  }).toList(),
                  onChanged: (value) => setDialogState(() => toId = value),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: productId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Product'),
                  items: products.map((product) {
                    return DropdownMenuItem(
                      value: product['id'].toString(),
                      child: Text(product['name']?.toString() ?? 'Product'),
                    );
                  }).toList(),
                  onChanged: (value) =>
                      setDialogState(() => productId = value),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: quantityController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Quantity',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final quantity = double.tryParse(quantityController.text);
                if (fromId == null ||
                    toId == null ||
                    productId == null ||
                    quantity == null ||
                    quantity <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Enter a valid quantity.')),
                  );
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Create draft'),
            ),
          ],
        ),
      ),
    );

    if (result != true || fromId == null || toId == null || productId == null) {
      quantityController.dispose();
      notesController.dispose();
      return;
    }

    final quantity = double.tryParse(quantityController.text);
    if (quantity == null || quantity <= 0) {
      quantityController.dispose();
      notesController.dispose();
      return;
    }

    setState(() => saving = true);
    try {
      await widget.service.createTransfer(
        businessId: widget.businessId,
        fromBranchId: fromId!,
        toBranchId: toId!,
        items: [
          {'productId': productId, 'quantity': quantity},
        ],
        notes: notesController.text,
      );
      if (!mounted) return;
      _message('Transfer draft created.');
      await _load();
    } catch (e) {
      if (mounted) _message(_errorMessage(e));
    } finally {
      quantityController.dispose();
      notesController.dispose();
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _dispatch(Map<String, dynamic> transfer) async {
    final confirmed = await _confirm(
      'Dispatch transfer?',
      'Stock will be deducted from the sending branch.',
    );
    if (!confirmed) return;

    await _perform(() => widget.service.dispatch(
      businessId: widget.businessId,
      transferId: transfer['id'].toString(),
    ));
  }

  Future<void> _cancel(Map<String, dynamic> transfer) async {
    final confirmed = await _confirm(
      'Cancel draft?',
      'This transfer draft will be cancelled.',
    );
    if (!confirmed) return;

    await _perform(() => widget.service.cancel(
      businessId: widget.businessId,
      transferId: transfer['id'].toString(),
    ));
  }

  Future<void> _receive(Map<String, dynamic> transfer) async {
    final items = (transfer['items'] as List? ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

    if (items.isEmpty) {
      _message('This transfer has no items.');
      return;
    }

    final controllers = <String, TextEditingController>{};
    for (final item in items) {
      final quantity = _number(item['quantity']);
      final received = _number(item['receivedQuantity']);
      controllers[item['id'].toString()] = TextEditingController(
        text: (quantity - received).clamp(0, double.infinity).toString(),
      );
    }

    bool finalize = false;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Receive stock'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...items.map((item) {
                  final id = item['id'].toString();
                  final product = Map<String, dynamic>.from(
                    item['product'] as Map? ?? {},
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextField(
                      controller: controllers[id],
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText:
                            '${product['name'] ?? 'Product'} received now',
                        helperText:
                            'Dispatched: ${item['quantity']} · Received: ${item['receivedQuantity'] ?? 0}',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  );
                }),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: finalize,
                  title: const Text('Finalize transfer'),
                  subtitle: const Text(
                    'Close even if some quantities are missing.',
                  ),
                  onChanged: (value) =>
                      setDialogState(() => finalize = value ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm receipt'),
            ),
          ],
        ),
      ),
    );

    if (result != true) {
      for (final controller in controllers.values) {
        controller.dispose();
      }
      return;
    }

    final receivedItems = <Map<String, dynamic>>[];
    for (final item in items) {
      final id = item['id'].toString();
      final quantity = double.tryParse(controllers[id]!.text) ?? 0;
      if (quantity > 0) {
        receivedItems.add({'itemId': id, 'quantity': quantity});
      }
    }

    for (final controller in controllers.values) {
      controller.dispose();
    }

    if (receivedItems.isEmpty && !finalize) {
      _message('Enter a quantity received or finalize the transfer.');
      return;
    }

    await _perform(() => widget.service.receive(
      businessId: widget.businessId,
      transferId: transfer['id'].toString(),
      items: receivedItems,
      finalize: finalize,
    ));
  }

  Future<void> _perform(Future<Map<String, dynamic>> Function() action) async {
    setState(() => saving = true);
    try {
      await action();
      if (!mounted) return;
      _message('Transfer updated.');
      await _load();
    } catch (e) {
      if (mounted) _message(_errorMessage(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<bool> _confirm(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Back'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Continue'),
              ),
            ],
          ),
        ) ??
        false;
  }

  double _number(dynamic value) =>
      double.tryParse(value?.toString() ?? '') ?? 0;

  String _branchName(dynamic id) {
    for (final branch in branches) {
      if (branch['id'].toString() == id.toString()) {
        return branch['name']?.toString() ?? 'Branch';
      }
    }
    return 'Branch';
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'RECEIVED':
        return Colors.green;
      case 'DISPATCHED':
      case 'PARTIALLY_RECEIVED':
        return Colors.blue;
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: saving ? null : _createTransfer,
        icon: const Icon(Icons.add),
        label: const Text('New transfer'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? ListView(
                    children: [
                      const SizedBox(height: 100),
                      Center(child: Text(error!)),
                      Center(
                        child: TextButton(
                          onPressed: _load,
                          child: const Text('Try again'),
                        ),
                      ),
                    ],
                  )
                : transfers.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 120),
                          Icon(Icons.swap_horiz, size: 54, color: Colors.grey),
                          SizedBox(height: 12),
                          Center(child: Text('No stock transfers yet')),
                          Center(
                            child: Text(
                              'Create a transfer to move stock between branches.',
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                        itemCount: transfers.length,
                        itemBuilder: (context, index) {
                          final transfer = transfers[index];
                          final status =
                              transfer['status']?.toString() ?? 'DRAFT';
                          final items = transfer['items'] as List? ?? [];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          transfer['transferNumber']
                                                  ?.toString() ??
                                              'Stock transfer',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                      Chip(
                                        label: Text(status.replaceAll('_', ' ')),
                                        backgroundColor:
                                            _statusColor(status).withAlpha(25),
                                        labelStyle: TextStyle(
                                          color: _statusColor(status),
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${_branchName(transfer['fromBranchId'])}  →  ${_branchName(transfer['toBranchId'])}',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                    ),
                                  ),
                                  const Divider(height: 22),
                                  ...items.map((rawItem) {
                                    final item = Map<String, dynamic>.from(
                                      rawItem as Map,
                                    );
                                    final product = Map<String, dynamic>.from(
                                      item['product'] as Map? ?? {},
                                    );
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 6,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              product['name']?.toString() ??
                                                  'Product',
                                            ),
                                          ),
                                          Text(
                                            '${item['receivedQuantity'] ?? 0} / ${item['quantity']}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                  if (transfer['notes'] != null &&
                                      transfer['notes'].toString().isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        transfer['notes'].toString(),
                                        style: const TextStyle(
                                          color: Colors.black54,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  if (saving) ...[
                                    const SizedBox(height: 12),
                                    const LinearProgressIndicator(),
                                  ],
                                  if (!saving) ...[
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        if (status == 'DRAFT') ...[
                                          OutlinedButton.icon(
                                            onPressed: () =>
                                                _cancel(transfer),
                                            icon: const Icon(Icons.close),
                                            label: const Text('Cancel'),
                                          ),
                                          FilledButton.icon(
                                            onPressed: () =>
                                                _dispatch(transfer),
                                            icon: const Icon(Icons.send),
                                            label: const Text('Dispatch'),
                                          ),
                                        ],
                                        if (status == 'DISPATCHED' ||
                                            status == 'PARTIALLY_RECEIVED')
                                          FilledButton.icon(
                                            onPressed: () =>
                                                _receive(transfer),
                                            icon: const Icon(Icons.inventory),
                                            label: const Text('Receive'),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
