import 'package:flutter/material.dart';

import '../data/purchasing_service.dart';
import '../../products/data/products_service.dart';
import '../../suppliers/data/suppliers_service.dart';

class PurchasingScreen extends StatefulWidget {
  final PurchasingService purchasingService;
  final ProductsService productsService;
  final SuppliersService suppliersService;
  final String businessId;
  final String branchId;

  const PurchasingScreen({
    super.key,
    required this.purchasingService,
    required this.productsService,
    required this.suppliersService,
    required this.businessId,
    required this.branchId,
  });

  @override
  State<PurchasingScreen> createState() => _PurchasingScreenState();
}

class _PurchasingScreenState extends State<PurchasingScreen> {
  List<Map<String, dynamic>> _orders = [];
  String? _statusFilter;
  bool _loading = true;
  bool _working = false;
  String? _error;

  static const _statuses = [
    'DRAFT',
    'ORDERED',
    'PARTIALLY_RECEIVED',
    'RECEIVED',
    'CANCELLED',
  ];

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final orders = await widget.purchasingService.getPurchaseOrders(
        businessId: widget.businessId,
        status: _statusFilter,
      );

      if (!mounted) return;
      setState(() {
        _orders = orders;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load purchase orders. Please try again.';
        _loading = false;
      });
    }
  }

  double _number(dynamic value) =>
      double.tryParse(value?.toString() ?? '') ?? 0;

  double _orderTotal(Map<String, dynamic> order) {
    final items = (order['items'] as List?) ?? [];
    return items.fold<double>(0, (total, item) {
      final row = Map<String, dynamic>.from(item as Map);
      return total + (_number(row['quantity']) * _number(row['unitCost']));
    });
  }

  String _money(double value) => value.toStringAsFixed(2);

  String _statusLabel(String status) {
    switch (status) {
      case 'PARTIALLY_RECEIVED':
        return 'Partially received';
      case 'DRAFT':
        return 'Draft';
      case 'ORDERED':
        return 'Ordered';
      case 'RECEIVED':
        return 'Received';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'RECEIVED':
        return Colors.green;
      case 'PARTIALLY_RECEIVED':
        return Colors.orange;
      case 'ORDERED':
        return Colors.blue;
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createOrder() async {
    try {
      final results = await Future.wait([
        widget.suppliersService.getSuppliers(widget.businessId),
        widget.productsService.getProducts(widget.businessId),
      ]);

      if (!mounted) return;

      final suppliers = results[0];
      final products = results[1];

      if (suppliers.isEmpty) {
        _message('Add a supplier before creating a purchase order.');
        return;
      }

      if (products.isEmpty) {
        _message('Add products before creating a purchase order.');
        return;
      }

      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => _CreatePurchaseOrderDialog(
          suppliers: suppliers,
          products: products,
        ),
      );

      if (result == null || !mounted) return;

      setState(() => _working = true);

      await widget.purchasingService.createPurchaseOrder(
        businessId: widget.businessId,
        supplierId: result['supplierId'] as String,
        branchId: widget.branchId,
        items: List<Map<String, dynamic>>.from(result['items'] as List),
        notes: result['notes'] as String?,
      );

      if (!mounted) return;
      setState(() => _working = false);
      _message('Purchase order created.');
      await _loadOrders();
    } catch (e) {
      if (!mounted) return;
      setState(() => _working = false);
      _message('Could not create purchase order. Please try again.');
    }
  }

  Future<void> _confirmOrder(String orderId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm purchase order?'),
        content: const Text('This will mark the draft order as ordered.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _working = true);
    try {
      await widget.purchasingService.confirmPurchaseOrder(
        businessId: widget.businessId,
        purchaseOrderId: orderId,
      );
      if (!mounted) return;
      _message('Purchase order confirmed.');
      setState(() => _working = false);
      await _loadOrders();
    } catch (e) {
      if (!mounted) return;
      setState(() => _working = false);
      _message('Could not confirm this order.');
    }
  }

  Future<void> _receiveOrder(Map<String, dynamic> order) async {
    final items = (order['items'] as List? ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .where(
          (item) =>
              _number(item['quantity']) - _number(item['receivedQuantity']) > 0,
        )
        .toList();

    if (items.isEmpty) {
      _message('There are no outstanding quantities to receive.');
      return;
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ReceivePurchaseOrderDialog(items: items),
    );

    if (result == null || !mounted) return;

    setState(() => _working = true);

    try {
      await widget.purchasingService.receivePurchaseOrder(
        businessId: widget.businessId,
        purchaseOrderId: order['id'].toString(),
        items: List<Map<String, dynamic>>.from(result['items'] as List),
        notes: result['notes'] as String?,
      );

      if (!mounted) return;
      _message('Stock received and inventory updated.');
      setState(() => _working = false);
      await _loadOrders();
    } catch (e) {
      if (!mounted) return;
      setState(() => _working = false);
      _message('Could not receive stock. Please check the quantities.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _statusFilter,
                    decoration: const InputDecoration(
                      labelText: 'Filter by status',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All orders'),
                      ),
                      ..._statuses.map(
                        (status) => DropdownMenuItem<String?>(
                          value: status,
                          child: Text(_statusLabel(status)),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _statusFilter = value);
                      _loadOrders();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _loading ? null : _loadOrders,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          if (_working) const LinearProgressIndicator(),
          Expanded(child: _buildOrderList()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _working ? null : _createOrder,
        icon: const Icon(Icons.add),
        label: const Text('New order'),
      ),
    );
  }

  Widget _buildOrderList() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _loadOrders, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_orders.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadOrders,
        child: ListView(
          children: const [
            SizedBox(height: 110),
            Icon(Icons.shopping_cart_outlined, size: 56, color: Colors.grey),
            SizedBox(height: 16),
            Center(
              child: Text(
                'No purchase orders yet',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
            SizedBox(height: 8),
            Center(child: Text('Create an order to start purchasing stock.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        itemCount: _orders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final order = _orders[index];
          final status = order['status']?.toString() ?? 'DRAFT';
          final supplier = order['supplier'] as Map? ?? {};
          final branch = order['branch'] as Map? ?? {};
          final items = (order['items'] as List?) ?? [];
          final total = _orderTotal(order);

          return Card(
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          order['orderNumber']?.toString() ?? 'Purchase order',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _statusColor(status).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _statusLabel(status),
                          style: TextStyle(
                            color: _statusColor(status),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Supplier: ${supplier['name'] ?? 'Unknown'}'),
                  Text('Branch: ${branch['name'] ?? 'Unknown'}'),
                  Text('${items.length} product line(s)'),
                  const SizedBox(height: 8),
                  Text(
                    'Estimated total: ${_money(total)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (status == 'DRAFT' ||
                      status == 'ORDERED' ||
                      status == 'PARTIALLY_RECEIVED') ...[
                    const Divider(height: 22),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (status == 'DRAFT')
                          OutlinedButton.icon(
                            onPressed: _working
                                ? null
                                : () => _confirmOrder(order['id'].toString()),
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Confirm order'),
                          ),
                        if (status == 'ORDERED' ||
                            status == 'PARTIALLY_RECEIVED')
                          FilledButton.icon(
                            onPressed: _working
                                ? null
                                : () => _receiveOrder(order),
                            icon: const Icon(Icons.inventory, size: 18),
                            label: const Text('Receive stock'),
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
    );
  }
}

class _CreatePurchaseOrderDialog extends StatefulWidget {
  final List<Map<String, dynamic>> suppliers;
  final List<Map<String, dynamic>> products;

  const _CreatePurchaseOrderDialog({
    required this.suppliers,
    required this.products,
  });

  @override
  State<_CreatePurchaseOrderDialog> createState() =>
      _CreatePurchaseOrderDialogState();
}

class _CreatePurchaseOrderDialogState
    extends State<_CreatePurchaseOrderDialog> {
  final _quantityController = TextEditingController(text: '1');
  final _costController = TextEditingController(text: '0');
  final _notesController = TextEditingController();

  String? _supplierId;
  String? _productId;
  final List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _supplierId = widget.suppliers.first['id']?.toString();
    _productId = widget.products.first['id']?.toString();
    _setDefaultCost();
  }

  void _setDefaultCost() {
    final product = widget.products.firstWhere(
      (item) => item['id'].toString() == _productId,
      orElse: () => {},
    );
    final cost = product['costPrice']?.toString() ?? '0';
    _costController.text = cost;
  }

  void _addItem() {
    final productId = _productId;
    final quantity = double.tryParse(_quantityController.text.trim());
    final cost = double.tryParse(_costController.text.trim());

    if (productId == null ||
        quantity == null ||
        quantity <= 0 ||
        cost == null ||
        cost < 0) {
      return;
    }

    if (_items.any((item) => item['productId'] == productId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That product is already on the order.')),
      );
      return;
    }

    setState(() {
      _items.add({
        'productId': productId,
        'quantity': quantity,
        'unitCost': cost,
      });
      _quantityController.text = '1';
      _costController.text = '0';
    });
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _costController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create purchase order'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _supplierId,
                decoration: const InputDecoration(labelText: 'Supplier'),
                items: widget.suppliers.map((supplier) {
                  return DropdownMenuItem(
                    value: supplier['id'].toString(),
                    child: Text(supplier['name']?.toString() ?? 'Supplier'),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _supplierId = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _productId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Product'),
                items: widget.products.map((product) {
                  return DropdownMenuItem(
                    value: product['id'].toString(),
                    child: Text(
                      '${product['name']} (${product['sku'] ?? ''})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _productId = value;
                    _setDefaultCost();
                  });
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _quantityController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Quantity'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _costController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Unit cost'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Add product'),
                ),
              ),
              if (_items.isNotEmpty) ...[
                const Divider(),
                const Text(
                  'Order items',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                ..._items.map((item) {
                  final product = widget.products.firstWhere(
                    (p) => p['id'].toString() == item['productId'],
                  );
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(product['name']?.toString() ?? 'Product'),
                    subtitle: Text('${item['quantity']} × ${item['unitCost']}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => setState(() => _items.remove(item)),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _items.isEmpty || _supplierId == null
              ? null
              : () => Navigator.pop(context, {
                  'supplierId': _supplierId,
                  'items': _items,
                  'notes': _notesController.text,
                }),
          child: const Text('Create order'),
        ),
      ],
    );
  }
}

class _ReceivePurchaseOrderDialog extends StatefulWidget {
  final List<Map<String, dynamic>> items;

  const _ReceivePurchaseOrderDialog({required this.items});

  @override
  State<_ReceivePurchaseOrderDialog> createState() =>
      _ReceivePurchaseOrderDialogState();
}

class _ReceivePurchaseOrderDialogState
    extends State<_ReceivePurchaseOrderDialog> {
  final Map<String, TextEditingController> _controllers = {};
  final _notesController = TextEditingController();

  double _number(dynamic value) =>
      double.tryParse(value?.toString() ?? '') ?? 0;

  @override
  void initState() {
    super.initState();
    for (final item in widget.items) {
      _controllers[item['id'].toString()] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    final receivedItems = <Map<String, dynamic>>[];

    for (final item in widget.items) {
      final id = item['id'].toString();
      final quantity = double.tryParse(_controllers[id]!.text.trim());

      if (quantity == null || quantity == 0) continue;

      final outstanding =
          _number(item['quantity']) - _number(item['receivedQuantity']);

      if (quantity < 0 || quantity > outstanding) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'A received quantity exceeds the outstanding amount.',
            ),
          ),
        );
        return;
      }

      receivedItems.add({'purchaseOrderItemId': id, 'quantity': quantity});
    }

    if (receivedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter at least one received quantity.')),
      );
      return;
    }

    Navigator.pop(context, {
      'items': receivedItems,
      'notes': _notesController.text,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Receive stock'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter the quantity received for each product. '
                'Leave items blank if they have not arrived.',
              ),
              const SizedBox(height: 12),
              ...widget.items.map((item) {
                final product = item['product'] as Map? ?? {};
                final remaining =
                    _number(item['quantity']) -
                    _number(item['receivedQuantity']);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product['name']?.toString() ?? 'Product',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Outstanding: ${remaining.toStringAsFixed(3)}',
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 105,
                        child: TextField(
                          controller: _controllers[item['id'].toString()],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Received',
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Receipt notes (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save receipt')),
      ],
    );
  }
}
