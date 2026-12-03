import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../data/customers_service.dart';

class CustomersScreen extends StatefulWidget {
  final CustomersService service;
  final String businessId;

  const CustomersScreen({
    super.key,
    required this.service,
    required this.businessId,
  });

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _customers = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await widget.service.getCustomers(
        widget.businessId,
        search: _searchController.text,
      );

      if (!mounted) return;
      setState(() {
        _customers = result;
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.response?.data is Map
            ? (error.response?.data['message']?.toString() ??
                  'Could not load customers.')
            : 'Could not connect to the server.';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Something went wrong while loading customers.';
        _loading = false;
      });
    }
  }

  Future<void> _showCustomerForm({Map<String, dynamic>? customer}) async {
    final name = TextEditingController(text: customer?['name']?.toString());
    final phone = TextEditingController(text: customer?['phone']?.toString());
    final email = TextEditingController(text: customer?['email']?.toString());
    final address = TextEditingController(
      text: customer?['address']?.toString(),
    );
    final notes = TextEditingController(text: customer?['notes']?.toString());

    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(customer == null ? 'Add customer' : 'Edit customer'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _field(name, 'Customer name', required: true),
                    _field(
                      phone,
                      'Phone number',
                      keyboard: TextInputType.phone,
                    ),
                    _field(
                      email,
                      'Email address',
                      keyboard: TextInputType.emailAddress,
                    ),
                    _field(address, 'Address'),
                    _field(notes, 'Notes', maxLines: 3),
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
                        if (customer == null) {
                          await widget.service.createCustomer(
                            businessId: widget.businessId,
                            name: name.text,
                            phone: phone.text,
                            email: email.text,
                            address: address.text,
                            notes: notes.text,
                          );
                        } else {
                          await widget.service.updateCustomer(
                            businessId: widget.businessId,
                            customerId: customer['id'].toString(),
                            name: name.text,
                            phone: phone.text,
                            email: email.text,
                            address: address.text,
                            notes: notes.text,
                          );
                        }

                        if (!mounted) return;
                        Navigator.pop(dialogContext);
                        await _loadCustomers();

                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              customer == null
                                  ? 'Customer added successfully.'
                                  : 'Customer updated successfully.',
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
                            content: Text(
                              message ?? 'Could not save customer.',
                            ),
                          ),
                        );
                      } catch (_) {
                        setDialogState(() => saving = false);
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(
                            content: Text('Could not save customer.'),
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
                  : const Text('Save customer'),
            ),
          ],
        ),
      ),
    );

    name.dispose();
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

  Future<void> _toggleActive(Map<String, dynamic> customer) async {
    try {
      await widget.service.updateCustomer(
        businessId: widget.businessId,
        customerId: customer['id'].toString(),
        name: customer['name'].toString(),
        isActive: customer['isActive'] != true,
      );
      await _loadCustomers();
    } on DioException catch (error) {
      if (!mounted) return;
      final message = error.response?.data is Map
          ? error.response?.data['message']?.toString()
          : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message ?? 'Could not update customer status.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update customer status.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCustomerForm(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add customer'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _loadCustomers(),
              decoration: InputDecoration(
                hintText: 'Search name, phone or email',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    _searchController.clear();
                    _loadCustomers();
                  },
                  icon: const Icon(Icons.clear),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _loadCustomers,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : _customers.isEmpty
                ? const Center(
                    child: Text('No customers yet. Add your first customer.'),
                  )
                : RefreshIndicator(
                    onRefresh: _loadCustomers,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                      itemCount: _customers.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final customer = _customers[index];
                        final active = customer['isActive'] == true;
                        final phone = customer['phone']?.toString() ?? '';
                        final email = customer['email']?.toString() ?? '';

                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Text(
                                customer['name']
                                    .toString()
                                    .substring(0, 1)
                                    .toUpperCase(),
                              ),
                            ),
                            title: Text(
                              customer['name'].toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              [
                                if (phone.isNotEmpty) phone,
                                if (email.isNotEmpty) email,
                                active ? 'Active' : 'Inactive',
                              ].join(' • '),
                            ),
                            isThreeLine: phone.isNotEmpty && email.isNotEmpty,
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _showCustomerForm(customer: customer);
                                } else if (value == 'toggle') {
                                  _toggleActive(customer);
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit customer'),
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
