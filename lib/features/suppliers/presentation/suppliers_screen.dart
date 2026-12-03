import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../data/suppliers_service.dart';

class SuppliersScreen extends StatefulWidget {
  final SuppliersService service;
  final String businessId;

  const SuppliersScreen({
    super.key,
    required this.service,
    required this.businessId,
  });

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _suppliers = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSuppliers() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await widget.service.getSuppliers(
        widget.businessId,
        search: _searchController.text,
      );

      if (!mounted) return;
      setState(() {
        _suppliers = result;
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.response?.data is Map
            ? (error.response?.data['message']?.toString() ??
                'Could not load suppliers.')
            : 'Could not connect to the server.';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Something went wrong while loading suppliers.';
        _loading = false;
      });
    }
  }

  Future<void> _showSupplierForm({Map<String, dynamic>? supplier}) async {
    final name = TextEditingController(text: supplier?['name']?.toString());
    final contact = TextEditingController(
      text: supplier?['contactPerson']?.toString(),
    );
    final phone = TextEditingController(text: supplier?['phone']?.toString());
    final email = TextEditingController(text: supplier?['email']?.toString());
    final address = TextEditingController(
      text: supplier?['address']?.toString(),
    );
    final notes = TextEditingController(text: supplier?['notes']?.toString());

    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(supplier == null ? 'Add supplier' : 'Edit supplier'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _field(name, 'Supplier name', required: true),
                    _field(contact, 'Contact person'),
                    _field(phone, 'Phone number',
                        keyboard: TextInputType.phone),
                    _field(email, 'Email address',
                        keyboard: TextInputType.emailAddress),
                    _field(address, 'Address'),
                    _field(notes, 'Notes', maxLines: 3),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving
                  ? null
                  : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;

                      setDialogState(() => saving = true);

                      try {
                        if (supplier == null) {
                          await widget.service.createSupplier(
                            businessId: widget.businessId,
                            name: name.text.trim(),
                            contactPerson: contact.text,
                            phone: phone.text,
                            email: email.text,
                            address: address.text,
                            notes: notes.text,
                          );
                        } else {
                          await widget.service.updateSupplier(
                            businessId: widget.businessId,
                            supplierId: supplier['id'].toString(),
                            name: name.text.trim(),
                            contactPerson: contact.text,
                            phone: phone.text,
                            email: email.text,
                            address: address.text,
                            notes: notes.text,
                          );
                        }

                        if (!mounted) return;
                        Navigator.pop(dialogContext);
                        _loadSuppliers();

                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              supplier == null
                                  ? 'Supplier added successfully.'
                                  : 'Supplier updated successfully.',
                            ),
                          ),
                        );
                      } on DioException catch (error) {
                        setDialogState(() => saving = false);
                        final message = error.response?.data is Map
                            ? error.response?.data['message']?.toString()
                            : null;
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text(message ?? 'Could not save supplier.'),
                          ),
                        );
                      } catch (_) {
                        setDialogState(() => saving = false);
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(
                            content: Text('Could not save supplier.'),
                          ),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save supplier'),
            ),
          ],
        ),
      ),
    );

    name.dispose();
    contact.dispose();
    phone.dispose();
    email.dispose();
    address.dispose();
    notes.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboard,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: required
            ? (value) => value == null || value.trim().length < 2
                ? 'Enter at least 2 characters'
                : null
            : null,
      ),
    );
  }

  Future<void> _toggleActive(Map<String, dynamic> supplier) async {
    try {
      await widget.service.updateSupplier(
        businessId: widget.businessId,
        supplierId: supplier['id'].toString(),
        name: supplier['name'].toString(),
        isActive: supplier['isActive'] != true,
      );
      _loadSuppliers();
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.response?.data is Map
                ? error.response?.data['message']?.toString() ??
                    'Could not update supplier.'
                : 'Could not update supplier.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F7),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSupplierForm(),
        backgroundColor: const Color(0xFF087F75),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add supplier'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onSubmitted: (_) => _loadSuppliers(),
              decoration: InputDecoration(
                hintText: 'Search suppliers...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: _loadSuppliers,
                  icon: const Icon(Icons.arrow_forward),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _EmptyState(
                        icon: Icons.cloud_off_outlined,
                        message: _error!,
                        action: TextButton(
                          onPressed: _loadSuppliers,
                          child: const Text('Try again'),
                        ),
                      )
                    : _suppliers.isEmpty
                        ? _EmptyState(
                            icon: Icons.local_shipping_outlined,
                            message: 'No suppliers found.',
                            action: const Text(
                              'Add your first supplier to get started.',
                              style: TextStyle(color: Colors.black54),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadSuppliers,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                              itemCount: _suppliers.length,
                              itemBuilder: (context, index) {
                                final supplier = _suppliers[index];
                                final active = supplier['isActive'] == true;

                                return Card(
                                  color: Colors.white,
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.all(12),
                                    leading: CircleAvatar(
                                      backgroundColor: const Color(0xFFE0F2EF),
                                      child: Text(
                                        supplier['name']
                                            .toString()
                                            .substring(0, 1)
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          color: Color(0xFF087F75),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      supplier['name'].toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 5),
                                      child: Text([
                                        if (supplier['contactPerson'] != null)
                                          supplier['contactPerson'].toString(),
                                        if (supplier['phone'] != null)
                                          supplier['phone'].toString(),
                                        if (supplier['email'] != null)
                                          supplier['email'].toString(),
                                      ].join(' • ')),
                                    ),
                                    isThreeLine: true,
                                    trailing: PopupMenuButton<String>(
                                      onSelected: (value) {
                                        if (value == 'edit') {
                                          _showSupplierForm(supplier: supplier);
                                        } else {
                                          _toggleActive(supplier);
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Edit'),
                                        ),
                                        PopupMenuItem(
                                          value: 'toggle',
                                          child: Text(
                                            active ? 'Deactivate' : 'Activate',
                                          ),
                                        ),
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
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final Widget? action;

  const _EmptyState({
    required this.icon,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: Colors.black26),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[
              const SizedBox(height: 8),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
