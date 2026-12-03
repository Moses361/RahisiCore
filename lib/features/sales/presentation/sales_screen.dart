import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../products/data/products_service.dart';
import '../data/sales_service.dart';

class _CartItem {
  final Map<String, dynamic> product;
  double quantity;

  _CartItem(this.product) : quantity = 1;

  String get id => product['id'].toString();
  String get name => product['name']?.toString() ?? 'Product';
  double get price => _number(product['sellingPrice']);
  double get lineTotal => price * quantity;
}

class _PaymentEntry {
  String method = 'CASH';
  final TextEditingController amountController = TextEditingController();
  final TextEditingController referenceController = TextEditingController();

  void dispose() {
    amountController.dispose();
    referenceController.dispose();
  }
}

double _number(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String _money(double value) => value.toStringAsFixed(2);

class SalesScreen extends StatefulWidget {
  final SalesService salesService;
  final ProductsService productsService;
  final String businessId;
  final String branchId;
  final bool isActive;

  const SalesScreen({
    super.key,
    required this.salesService,
    required this.productsService,
    required this.businessId,
    required this.branchId,
    this.isActive = false,
  });

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final _searchController = TextEditingController();
  final _discountController = TextEditingController(text: '0');
  final List<_CartItem> _cart = [];
  final List<_PaymentEntry> _payments = [];

  List<Map<String, dynamic>> _products = [];
  bool _loading = true;
  bool _working = false;
  String? _error;

  double get _subtotal =>
      _cart.fold(0, (total, item) => total + item.lineTotal);

  double get _discount => _number(_discountController.text);

  double get _total => (_subtotal - _discount).clamp(0, double.infinity);

  double get _paid => _payments.fold(
    0,
    (total, payment) => total + _number(payment.amountController.text),
  );

  @override
  void initState() {
    super.initState();
    _payments.add(_PaymentEntry());
    _loadProducts();
  }

  @override
  void didUpdateWidget(covariant SalesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _loadProducts();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _discountController.dispose();
    for (final payment in _payments) {
      payment.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final products = await widget.productsService.getProducts(
        widget.businessId,
        search: _searchController.text,
      );

      if (!mounted) return;
      setState(() {
        _products = products;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _errorMessage(error);
      });
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        final message = data['message'];
        return message is List ? message.join(', ') : message.toString();
      }
      return error.message ?? 'The request failed. Please try again.';
    }
    return error.toString();
  }

  void _addProduct(Map<String, dynamic> product) {
    final id = product['id']?.toString();
    if (id == null) return;

    setState(() {
      final existing = _cart.where((item) => item.id == id).firstOrNull;
      if (existing != null) {
        existing.quantity += 1;
      } else {
        _cart.add(_CartItem(product));
      }
    });
  }

  void _changeQuantity(_CartItem item, double change) {
    setState(() {
      item.quantity += change;
      if (item.quantity <= 0) {
        _cart.remove(item);
      }
    });
  }

  void _addPayment() {
    setState(() {
      _payments.add(_PaymentEntry());
    });
  }

  void _removePayment(int index) {
    if (_payments.length <= 1) return;
    setState(() {
      _payments.removeAt(index).dispose();
    });
  }

  Future<void> _checkout() async {
    if (_cart.isEmpty) {
      _showMessage('Add at least one product to the cart.');
      return;
    }

    if (_discount < 0 || _discount > _subtotal) {
      _showMessage('Please enter a valid discount.');
      return;
    }

    if (_total <= 0) {
      _showMessage('The sale total must be greater than zero.');
      return;
    }

    if (_payments.any((p) => _number(p.amountController.text) <= 0)) {
      _showMessage('Every payment must have an amount greater than zero.');
      return;
    }

    if ((_paid - _total).abs() > 0.001) {
      _showMessage(
        'Payment total (${_money(_paid)}) must equal sale total (${_money(_total)}).',
      );
      return;
    }

    setState(() => _working = true);

    try {
      final sale = await widget.salesService.createSale(
        businessId: widget.businessId,
        branchId: widget.branchId,
        discountAmount: _discount,
        items: _cart
            .map((item) => {'productId': item.id, 'quantity': item.quantity})
            .toList(),
        payments: _payments
            .map(
              (payment) => {
                'method': payment.method,
                'amount': _number(payment.amountController.text),
                if (payment.referenceController.text.trim().isNotEmpty)
                  'reference': payment.referenceController.text.trim(),
              },
            )
            .toList(),
      );

      if (!mounted) return;

      setState(() {
        _cart.clear();
        _discountController.text = '0';
        for (final payment in _payments) {
          payment.dispose();
        }
        _payments
          ..clear()
          ..add(_PaymentEntry());
        _working = false;
      });

      await _showReceipt(sale);
      await _loadProducts();
    } catch (error) {
      if (!mounted) return;
      setState(() => _working = false);
      _showMessage(_errorMessage(error));
    }
  }

  Future<void> _showReceipt(Map<String, dynamic> sale) async {
    final saleNumber = sale['saleNumber']?.toString() ?? 'Sale completed';
    final total = _number(sale['totalAmount']);

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: AppTheme.primary, size: 48),
        title: const Text('Sale completed'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sale number'),
            SelectableText(
              saleNumber,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text('Total paid'),
            Text(
              _money(total),
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            const Text('The sale has been saved and stock updated.'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _sectionTitle(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Find products'),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by product name or SKU',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: () {
                  _searchController.clear();
                  _loadProducts();
                },
                icon: const Icon(Icons.clear),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onSubmitted: (_) => _loadProducts(),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(_error!),
                    TextButton(
                      onPressed: _loadProducts,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (_products.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No products found.'),
            )
          else
            ..._products.map((product) {
              final name = product['name']?.toString() ?? 'Product';
              final sku = product['sku']?.toString() ?? '';
              final price = _number(product['sellingPrice']);

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(sku),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _money(price),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        tooltip: 'Add to cart',
                        onPressed: () => _addProduct(product),
                        icon: const Icon(
                          Icons.add_circle,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const Divider(height: 28),
          _sectionTitle(
            'Shopping cart',
            trailing: Text('${_cart.length} products'),
          ),
          if (_cart.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text('Your cart is empty. Add products above.'),
            )
          else
            ..._cart.map(
              (item) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${_money(item.price)} × ${item.quantity}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              _money(item.lineTotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _changeQuantity(item, -1),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(item.quantity.toStringAsFixed(0)),
                      IconButton(
                        onPressed: () => _changeQuantity(item, 1),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _discountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Discount amount',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          _totalRow('Subtotal', _subtotal),
          _totalRow('Discount', _discount),
          _totalRow('Total', _total, emphasized: true),
          const Divider(height: 28),
          _sectionTitle(
            'Payments',
            trailing: TextButton.icon(
              onPressed: _addPayment,
              icon: const Icon(Icons.add),
              label: const Text('Split payment'),
            ),
          ),
          ...List.generate(_payments.length, (index) {
            final payment = _payments[index];

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: payment.method,
                            decoration: const InputDecoration(
                              labelText: 'Payment method',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'CASH',
                                child: Text('Cash'),
                              ),
                              DropdownMenuItem(
                                value: 'MOBILE_MONEY',
                                child: Text('Mobile money'),
                              ),
                              DropdownMenuItem(
                                value: 'CARD',
                                child: Text('Card'),
                              ),
                              DropdownMenuItem(
                                value: 'BANK_TRANSFER',
                                child: Text('Bank transfer'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => payment.method = value);
                              }
                            },
                          ),
                        ),
                        if (_payments.length > 1)
                          IconButton(
                            onPressed: () => _removePayment(index),
                            icon: const Icon(Icons.delete_outline),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: payment.amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: payment.referenceController,
                      decoration: const InputDecoration(
                        labelText: 'Reference (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          _totalRow('Amount entered', _paid),
          _totalRow('Balance', _total - _paid),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _working ? null : _checkout,
            icon: _working
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.point_of_sale),
            label: Text(_working ? 'Processing sale...' : 'Complete sale'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _totalRow(String label, double amount, {bool emphasized = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: emphasized ? FontWeight.bold : FontWeight.normal,
                fontSize: emphasized ? 17 : 14,
              ),
            ),
          ),
          Text(
            _money(amount),
            style: TextStyle(
              fontWeight: emphasized ? FontWeight.bold : FontWeight.w500,
              fontSize: emphasized ? 19 : 14,
              color: emphasized ? AppTheme.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}
