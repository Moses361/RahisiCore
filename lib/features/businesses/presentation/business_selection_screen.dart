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
  String? _error;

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
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Could not load businesses. Check your connection.';
        _loading = false;
      });
    }
  }

  Future<void> _selectBusiness(
    Map<String, dynamic> business,
  ) async {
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
        'No businesses found',
        'Your account does not have a business yet.',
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
      ],
    );
  }

  Widget _branchView() {
    if (_loadingBranches) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_branches.isEmpty) {
      return _emptyView(
        'No branches found',
        'This business does not have any branches available yet.',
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

  Widget _emptyView(String title, String message) {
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
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _loadBusinesses,
              child: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
