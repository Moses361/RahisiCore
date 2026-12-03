import 'package:flutter/material.dart';

import '../data/businesses_service.dart';

class BusinessSelectionScreen extends StatefulWidget {
  final BusinessesService businessesService;
  final void Function(
    Map<String, dynamic> business,
    Map<String, dynamic> branch,
  ) onSelected;

  const BusinessSelectionScreen({
    super.key,
    required this.businessesService,
    required this.onSelected,
  });

  @override
  State<BusinessSelectionScreen> createState() =>
      _BusinessSelectionScreenState();
}

class _BusinessSelectionScreenState
    extends State<BusinessSelectionScreen> {
  List<Map<String, dynamic>> _businesses = [];
  List<Map<String, dynamic>> _branches = [];

  Map<String, dynamic>? _selectedBusiness;

  bool _loading = true;
  bool _loadingBranches = false;
  bool _creating = false;
  String? _error;

  static const industries = {
    'GENERAL': 'General Business',
    'RETAIL': 'Retail',
    'AGROVET': 'Agrovet',
    'PHARMACY': 'Pharmacy',
    'HARDWARE': 'Hardware',
    'MOTORCYCLE_SPARES': 'Motorcycle Spares',
    'PROPERTY_RENTALS': 'Property Rentals',
  };

  @override
  void initState() {
    super.initState();
    _loadBusinesses();
  }

  Future<void> _loadBusinesses() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final businesses = await widget.businessesService.getBusinesses();
      if (!mounted) return;

      setState(() {
        _businesses = businesses;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'Could not load businesses. Check your connection.';
        _loading = false;
      });
    }
  }

  Future<void> _selectBusiness(Map<String, dynamic> business) async {
  setState(() {
    _selectedBusiness = business;
    _branches = [];
    _loadingBranches = true;
  });

  try {
    final branches = await widget.businessesService.getBranches(
      business['id'].toString(),
    );

    if (!mounted) return;

    setState(() {
      _branches = branches;
      _loadingBranches = false;
    });

    // A single branch can be selected automatically.
    if (branches.length == 1) {
      _selectBranch(branches.first);
    }
  } catch (_) {
    if (!mounted) return;

    setState(() {
      _loadingBranches = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not load branches.')),
    );
  }
}

  Future<void> _createBusiness() async {
    final nameController = TextEditingController();
    String industry = 'RETAIL';

    final details = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create your business'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Business name',
                    hintText: 'e.g. RahisiCore Demo Store',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: industry,
                  decoration: const InputDecoration(
                    labelText: 'Industry',
                    border: OutlineInputBorder(),
                  ),
                  items: industries.entries.map((entry) {
                    return DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => industry = value);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.length < 2) return;

                Navigator.pop(dialogContext, {
                  'name': name,
                  'industry': industry,
                });
              },
              child: const Text('Create business'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();

    if (details == null || !mounted) return;

    setState(() => _creating = true);

    try {
      final business = await widget.businessesService.createBusiness(
        name: details['name']!,
        industry: details['industry']!,
      );

      if (!mounted) return;

      setState(() {
        _creating = false;
        _businesses = [business, ..._businesses];
      });

      await _selectBusiness(business);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Business created successfully!'),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() => _creating = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not create business. Please try again.'),
        ),
      );
    }
  }

  Future<void> _createBranch() async {
    final nameController = TextEditingController();
    final codeController = TextEditingController(text: 'MAIN');

    final details = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create your first branch'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Branch name',
                hintText: 'e.g. Main Branch',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: codeController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Branch code',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameController.text.trim();
              final code = codeController.text.trim();

              if (name.length < 2 || code.length < 2) return;

              Navigator.pop(dialogContext, {
                'name': name,
                'code': code,
              });
            },
            child: const Text('Create branch'),
          ),
        ],
      ),
    );

    nameController.dispose();
    codeController.dispose();

    if (details == null || !mounted || _selectedBusiness == null) return;

    setState(() => _creating = true);

    try {
      final branch = await widget.businessesService.createBranch(
        businessId: _selectedBusiness!['id'].toString(),
        name: details['name']!,
        code: details['code']!,
      );

      if (!mounted) return;

      setState(() {
        _creating = false;
        _branches = [branch, ..._branches];
      });

      _selectBranch(branch);
    } catch (_) {
      if (!mounted) return;

      setState(() => _creating = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not create branch. Check the details and retry.'),
        ),
      );
    }
  }

  void _selectBranch(Map<String, dynamic> branch) {
    widget.onSelected(_selectedBusiness!, branch);
  }

  @override
  Widget build(BuildContext context) {
    final choosingBranch = _selectedBusiness != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          choosingBranch ? 'Select a branch' : 'Select your business',
        ),
        leading: choosingBranch
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() {
                    _selectedBusiness = null;
                    _branches = [];
                  });
                },
              )
            : null,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _creating
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _errorView()
                  : choosingBranch
                      ? _branchView()
                      : _businessView(),
    );
  }

  Widget _businessView() {
    if (_businesses.isEmpty) {
      return _emptyView(
        'Welcome to RahisiCore',
        'Create your business to get started with products, inventory, sales and more.',
        'Create your business',
        _createBusiness,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Choose the business you want to manage.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 16),
        ..._businesses.map((business) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.storefront),
              ),
              title: Text(
                business['name']?.toString() ?? 'Unnamed business',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                business['industry']?.toString() ?? 'General business',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _selectBusiness(business),
            ),
          );
        }),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _createBusiness,
          icon: const Icon(Icons.add_business),
          label: const Text('Add another business'),
        ),
      ],
    );
  }

  Widget _branchView() {
    if (_loadingBranches) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_branches.isEmpty) {
      return _emptyView(
        'No branches yet',
        'Create your first branch to start managing this business.',
        'Create first branch',
        _createBranch,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          _selectedBusiness?['name']?.toString() ?? '',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Choose the branch you want to work in.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 16),
        ..._branches.map((branch) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.location_on_outlined),
              ),
              title: Text(
                branch['name']?.toString() ?? 'Unnamed branch',
              ),
              subtitle: Text(branch['code']?.toString() ?? ''),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _selectBranch(branch),
            ),
          );
        }),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _createBranch,
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Add another branch'),
        ),
      ],
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loadBusinesses,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyView(
    String title,
    String message,
    String actionLabel,
    VoidCallback onAction,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.store_outlined, size: 55),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: Text(actionLabel),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _loadBusinesses,
              child: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
