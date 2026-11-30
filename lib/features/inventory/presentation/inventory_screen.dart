import 'package:flutter/material.dart';

import '../../products/data/products_service.dart';
import '../data/inventory_service.dart';

class InventoryScreen extends StatefulWidget {
  final InventoryService inventoryService;
  final ProductsService productsService;
  final String businessId;
  final String branchId;

  const InventoryScreen({
    super.key,
    required this.inventoryService,
    required this.productsService,
    required this.businessId,
    required this.branchId,
  });

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchController = TextEditingController();

  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _products = [];

  bool _isLoading = true;
  bool _lowStockOnly = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInventory();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await widget.productsService.getProducts(
        widget.businessId,
      );

      if (mounted) setState(() => _products = products);
    } catch (error) {
      debugPrint('Products loading failed: $error');
    }
  }

  Future<void> _loadInventory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final items = await widget.inventoryService.getInventory(
        businessId: widget.businessId,
        branchId: widget.branchId,
        search: _searchController.text,
        lowStock: _lowStockOnly,
      );

      if (!mounted) return;

      setState(() {
        _items = items;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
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

  void _message(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : null,
      ),
    );
  }

  Future<void> _stockDialog({required bool receive}) async {
    if (_products.isEmpty) {
      await _loadProducts();
    }

    if (!mounted) return;

    if (_products.isEmpty) {
      _message('Create a product first before recording stock.', error: true);
      return;
    }

    final formKey = GlobalKey<FormState>();
    final quantityController = TextEditingController();
    final reorderController = TextEditingController();
    final referenceController = TextEditingController();
    final reasonController = TextEditingController();

    String? selectedProductId = _products.first['id']?.toString();
    String direction = 'IN';
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(receive ? 'Receive stock' : 'Adjust stock'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedProductId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Product'),
                      items: _products.map((product) {
                        return DropdownMenuItem<String>(
                          value: product['id'].toString(),
                          child: Text(
                            product['name']?.toString() ?? 'Unnamed product',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() => selectedProductId = value);
                      },
                      validator: (value) =>
                          value == null ? 'Select a product' : null,
                    ),
                    const SizedBox(height: 12),
                    if (!receive)
                      DropdownButtonFormField<String>(
                        value: direction,
                        decoration: const InputDecoration(
                          labelText: 'Adjustment direction',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'IN', child: Text('Stock IN')),
                          DropdownMenuItem(value: 'OUT', child: Text('Stock OUT')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => direction = value);
                          }
                        },
                      ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: quantityController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        hintText: 'e.g. 10',
                      ),
                      validator: (value) {
                        final number = double.tryParse(value ?? '');
                        if (number == null || number <= 0) {
                          return 'Enter a quantity greater than zero';
                        }
                        return null;
                      },
                    ),
                    if (receive) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: reorderController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Reorder level (optional)',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) return null;
                          final number = double.tryParse(value);
                          if (number == null || number < 0) {
                            return 'Enter a valid reorder level';
                          }
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: reasonController,
                      decoration: InputDecoration(
                        labelText: receive ? 'Reason (optional)' : 'Reason',
                        hintText: receive
                            ? 'Supplier delivery'
                            : 'Stock count correction',
                      ),
                      maxLength: 500,
                      validator: (value) {
                        if (!receive && (value == null || value.trim().isEmpty)) {
                          return 'Reason is required';
                        }
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: referenceController,
                      decoration: const InputDecoration(
                        labelText: 'Reference (optional)',
                        hintText: 'Invoice or reference number',
                      ),
                      maxLength: 100,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;

                      setDialogState(() => saving = true);

                      try {
                        final quantity =
                            double.parse(quantityController.text.trim());
                        final reference = referenceController.text.trim();

                        if (receive) {
                          await widget.inventoryService.receiveStock(
                            businessId: widget.businessId,
                            branchId: widget.branchId,
                            productId: selectedProductId!,
                            quantity: quantity,
                            reorderLevel: reorderController.text.trim().isEmpty
                                ? null
                                : double.parse(reorderController.text.trim()),
                            reference: reference.isEmpty ? null : reference,
                            reason: reasonController.text.trim().isEmpty
                                ? null
                                : reasonController.text.trim(),
                          );
                        } else {
                          await widget.inventoryService.adjustStock(
                            businessId: widget.businessId,
                            branchId: widget.branchId,
                            productId: selectedProductId!,
                            quantity: quantity,
                            direction: direction,
                            reason: reasonController.text.trim(),
                            reference: reference.isEmpty ? null : reference,
                          );
                        }

                        if (!mounted) return;
                        Navigator.pop(dialogContext);
                        _message(receive
                            ? 'Stock received successfully.'
                            : 'Stock adjusted successfully.');
                        await _loadInventory();
                      } catch (error) {
                        setDialogState(() => saving = false);
                        _message('Stock operation failed: $error', error: true);
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(receive ? 'Receive stock' : 'Save adjustment'),
            ),
          ],
        ),
      ),
    );

    quantityController.dispose();
    reorderController.dispose();
    referenceController.dispose();
    reasonController.dispose();
  }

  Future<void> _showMovements() async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final movements = await widget.inventoryService.getMovements(
        businessId: widget.businessId,
        branchId: widget.branchId,
      );

      if (!mounted) return;
      Navigator.pop(context);

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Stock movement history'),
          content: SizedBox(
            width: 500,
            height: 430,
            child: movements.isEmpty
                ? const Center(child: Text('No stock movements recorded yet.'))
                : ListView.separated(
                    itemCount: movements.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final movement = movements[index];
                      final product = movement['product'] is Map
                          ? Map<String, dynamic>.from(
                              movement['product'] as Map,
                            )
                          : <String, dynamic>{};

                      final type = movement['type']?.toString() ?? 'MOVEMENT';
                      final date = DateTime.tryParse(
                        movement['createdAt']?.toString() ?? '',
                      );

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          product['name']?.toString() ?? 'Unknown product',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          [
                            type.replaceAll('_', ' '),
                            if (date != null) date.toLocal().toString().substring(0, 16),
                            if ((movement['reason']?.toString() ?? '').isNotEmpty)
                              movement['reason'].toString(),
                            if ((movement['reference']?.toString() ?? '').isNotEmpty)
                              'Ref: ${movement['reference']}',
                          ].join('\n'),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _quantity(movement['quantity']),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              '${_quantity(movement['previousQuantity'])} → ${_quantity(movement['newQuantity'])}',
                              style: const TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                        isThreeLine: true,
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        Navigator.pop(context);
        _message('Could not load stock movements: $error', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lowStockCount = _items.where((item) {
      return _number(item['quantity']) <= _number(item['reorderLevel']);
    }).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _loadInventory(),
            decoration: InputDecoration(
              hintText: 'Search products or SKU',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Search',
                icon: const Icon(Icons.arrow_forward),
                onPressed: _loadInventory,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'Products',
                  value: '${_items.length}',
                  icon: Icons.inventory_2_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryCard(
                  title: 'Low stock',
                  value: '$lowStockCount',
                  icon: Icons.warning_amber_outlined,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                selected: _lowStockOnly,
                label: const Text('Low stock'),
                onSelected: (selected) {
                  setState(() => _lowStockOnly = selected);
                  _loadInventory();
                },
              ),
              OutlinedButton.icon(
                onPressed: () => _stockDialog(receive: true),
                icon: const Icon(Icons.add_box_outlined),
                label: const Text('Receive'),
              ),
              OutlinedButton.icon(
                onPressed: () => _stockDialog(receive: false),
                icon: const Icon(Icons.tune),
                label: const Text('Adjust'),
              ),
              IconButton(
                tooltip: 'Movement history',
                onPressed: _showMovements,
                icon: const Icon(Icons.history),
              ),
              IconButton(
                tooltip: 'Refresh inventory',
                onPressed: _isLoading ? null : _loadInventory,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Expanded(child: _buildContent()),
      ],
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48),
              const SizedBox(height: 12),
              const Text('Could not load inventory'),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadInventory,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadInventory,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 100),
            Icon(Icons.inventory_2_outlined, size: 55, color: Colors.black26),
            SizedBox(height: 12),
            Center(child: Text('No inventory records found')),
            SizedBox(height: 6),
            Center(
              child: Text(
                'Add products and receive stock to get started.',
                style: TextStyle(color: Colors.black54),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInventory,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = _items[index];
          final product = item['product'] is Map
              ? Map<String, dynamic>.from(item['product'] as Map)
              : <String, dynamic>{};

          final quantity = _number(item['quantity']);
          final reorderLevel = _number(item['reorderLevel']);
          final isLow = quantity <= reorderLevel;

          final name = product['name']?.toString() ?? 'Unnamed product';
          final sku = product['sku']?.toString() ?? 'No SKU';
          final unit = product['unit']?.toString() ?? 'PIECE';

          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: CircleAvatar(
                backgroundColor: isLow
                    ? Colors.orange.shade50
                    : const Color(0xFFE0F2EF),
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: isLow
                      ? Colors.orange.shade800
                      : const Color(0xFF087F75),
                ),
              ),
              title: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '$sku • Reorder at ${_quantity(item['reorderLevel'])}',
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _quantity(item['quantity']),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    isLow ? 'Low stock' : unit,
                    style: TextStyle(
                      fontSize: 11,
                      color: isLow ? Colors.orange.shade800 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF087F75)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
