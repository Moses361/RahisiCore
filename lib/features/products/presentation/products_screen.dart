import 'package:flutter/material.dart';

import '../data/products_service.dart';

class ProductsScreen extends StatefulWidget {
  final ProductsService productsService;
  final String businessId;

  const ProductsScreen({
    super.key,
    required this.productsService,
    required this.businessId,
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchController = TextEditingController();

  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        widget.productsService.getProducts(
          widget.businessId,
          search: _searchController.text,
        ),
        widget.productsService.getCategories(widget.businessId),
      ]);

      if (!mounted) return;

      setState(() {
        _products = results[0];
        _categories = results[1];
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

  String _money(dynamic value) {
    final amount = double.tryParse(value?.toString() ?? '') ?? 0;
    return amount.toStringAsFixed(2);
  }

  Future<void> _showProductForm() async {
    final nameController = TextEditingController();
    final skuController = TextEditingController();
    final sellingController = TextEditingController();
    final costController = TextEditingController(text: '0');
    final unitController = TextEditingController(text: 'PIECE');
    String? categoryId;
    bool saving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add product'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Product name *'),
                    ),
                    TextField(
                      controller: skuController,
                      decoration: const InputDecoration(labelText: 'SKU *'),
                    ),
                    TextField(
                      controller: sellingController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Selling price *'),
                    ),
                    TextField(
                      controller: costController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Cost price'),
                    ),
                    TextField(
                      controller: unitController,
                      decoration: const InputDecoration(labelText: 'Unit'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: categoryId,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: _categories.map((category) {
                        return DropdownMenuItem<String>(
                          value: category['id']?.toString(),
                          child: Text(category['name']?.toString() ?? 'Category'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() => categoryId = value);
                      },
                    ),
                  ],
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
                          final name = nameController.text.trim();
                          final sku = skuController.text.trim();
                          final selling = double.tryParse(sellingController.text.trim());
                          final cost = double.tryParse(costController.text.trim()) ?? 0;

                          if (name.length < 2 || sku.length < 2 || selling == null || selling < 0 || cost < 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Enter a valid name, SKU and prices.')),
                            );
                            return;
                          }

                          setDialogState(() => saving = true);

                          try {
                            await widget.productsService.createProduct(
                              businessId: widget.businessId,
                              name: name,
                              sku: sku,
                              sellingPrice: selling,
                              costPrice: cost,
                              categoryId: categoryId,
                              unit: unitController.text.trim().isEmpty
                                  ? 'PIECE'
                                  : unitController.text.trim(),
                            );

                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);

                            await _loadProducts();

                            if (!mounted) return;
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(content: Text('Product created successfully.')),
                            );
                          } catch (error) {
                            setDialogState(() => saving = false);
                            if (!dialogContext.mounted) return;
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(content: Text('Could not create product: $error')),
                            );
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save product'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    skuController.dispose();
    sellingController.dispose();
    costController.dispose();
    unitController.dispose();
  }

  Future<void> _showCategoryForm() async {
    final controller = TextEditingController();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add category'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Category name',
              hintText: 'e.g. Beverages',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final name = controller.text.trim();

                if (name.length < 2) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Enter at least 2 characters.')),
                  );
                  return;
                }

                try {
                  await widget.productsService.createCategory(
                    businessId: widget.businessId,
                    name: name,
                  );

                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  await _loadProducts();
                } catch (error) {
                  if (!dialogContext.mounted) return;
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text('Could not create category: $error')),
                  );
                }
              },
              child: const Text('Save category'),
            ),
          ],
        );
      },
    );

    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _loadProducts(),
            decoration: InputDecoration(
              hintText: 'Search products or SKU',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: _loadProducts,
                icon: const Icon(Icons.arrow_forward),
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
                child: Text(
                  '${_products.length} products',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton.icon(
                onPressed: _showCategoryForm,
                icon: const Icon(Icons.category_outlined),
                label: const Text('Categories'),
              ),
              const SizedBox(width: 4),
              FilledButton.icon(
                onPressed: _showProductForm,
                icon: const Icon(Icons.add),
                label: const Text('Add'),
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
              const Text('Could not load products'),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadProducts,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_products.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadProducts,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 100),
            Icon(Icons.inventory_2_outlined, size: 55, color: Colors.black26),
            SizedBox(height: 12),
            Center(child: Text('No products found')),
            SizedBox(height: 6),
            Center(child: Text('Add your first product to get started.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _products.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final product = _products[index];

          return Card(
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.inventory_2_outlined),
              ),
              title: Text(
                product['name']?.toString() ?? 'Unnamed product',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${product['sku'] ?? 'No SKU'} • ${product['category'] is Map ? product['category']['name'] : 'Uncategorised'}',
              ),
              trailing: Text(
                _money(product['sellingPrice']),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          );
        },
      ),
    );
  }
}
