import 'package:flutter/material.dart';

import '../data/reports_service.dart';
import '../../businesses/data/businesses_service.dart';

class ReportsScreen extends StatefulWidget {
  final ReportsService service;
  final BusinessesService businessesService;
  final String businessId;
  final String currentBranchId;

  const ReportsScreen({
    super.key,
    required this.service,
    required this.businessesService,
    required this.businessId,
    required this.currentBranchId,
  });

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Map<String, dynamic> _report = {};
  List<Map<String, dynamic>> _branches = [];
  String? _branchId;
  DateTimeRange? _dateRange;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _branchId = widget.currentBranchId;
    _load();
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value) {
    return 'KSh ${_number(value).toStringAsFixed(2)}';
  }

  String _date(DateTime value) {
    return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        widget.businessesService.getBranches(widget.businessId),
        widget.service.getSummary(
          businessId: widget.businessId,
          from: _dateRange == null ? null : _date(_dateRange!.start),
          to: _dateRange == null ? null : _date(_dateRange!.end),
          branchId: _branchId,
        ),
      ]);

      if (!mounted) return;

      setState(() {
        _branches = results[0] as List<Map<String, dynamic>>;
        _report = results[1] as Map<String, dynamic>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _selectDates() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _dateRange,
      helpText: 'Select report period',
    );

    if (selected == null || !mounted) return;

    setState(() => _dateRange = selected);
    await _load();
  }

  Widget _metric(
    String title,
    dynamic value,
    IconData icon, {
    bool currency = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5ECEA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF087F75), size: 24),
          const SizedBox(height: 12),
          Text(
            currency ? _money(value) : value.toString(),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172B3A),
            ),
          ),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5ECEA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (children.isEmpty)
            const Text(
              'No data for this period.',
              style: TextStyle(color: Colors.black54),
            )
          else
            ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sales = Map<String, dynamic>.from(_report['sales'] ?? {});
    final expenses = Map<String, dynamic>.from(_report['expenses'] ?? {});
    final inventory = Map<String, dynamic>.from(_report['inventory'] ?? {});
    final expenseCategories =
        (expenses['categories'] as List? ?? []).cast<Map>();
    final payments = (_report['payments'] as List? ?? []).cast<Map>();
    final products = (_report['topProducts'] as List? ?? []).cast<Map>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Business Reports'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 42),
                        const SizedBox(height: 12),
                        const Text('Could not load reports'),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      DropdownButtonFormField<String?>(
                        initialValue: _branchId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Branch',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('All branches'),
                          ),
                          ..._branches.map(
                            (branch) => DropdownMenuItem<String?>(
                              value: branch['id']?.toString(),
                              child: Text(
                                branch['name']?.toString() ?? 'Branch',
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) async {
                          setState(() => _branchId = value);
                          await _load();
                        },
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _selectDates,
                        icon: const Icon(Icons.calendar_month),
                        label: Text(
                          _dateRange == null
                              ? 'All dates'
                              : '${_date(_dateRange!.start)} to ${_date(_dateRange!.end)}',
                        ),
                      ),
                      if (_dateRange != null)
                        TextButton(
                          onPressed: () async {
                            setState(() => _dateRange = null);
                            await _load();
                          },
                          child: const Text('Clear date filter'),
                        ),
                      const SizedBox(height: 16),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.55,
                        children: [
                          _metric(
                            'Sales',
                            sales['total'] ?? 0,
                            Icons.payments_outlined,
                            currency: true,
                          ),
                          _metric(
                            'Transactions',
                            sales['transactions'] ?? 0,
                            Icons.receipt_long_outlined,
                          ),
                          _metric(
                            'Average sale',
                            sales['average'] ?? 0,
                            Icons.trending_up,
                            currency: true,
                          ),
                          _metric(
                            'Expenses',
                            expenses['total'] ?? 0,
                            Icons.money_off_outlined,
                            currency: true,
                          ),
                          _metric(
                            'Operating balance*',
                            _report['operatingBalanceEstimate'] ?? 0,
                            Icons.account_balance_wallet_outlined,
                            currency: true,
                          ),
                          _metric(
                            'Low-stock records',
                            inventory['lowStockCount'] ?? 0,
                            Icons.warning_amber_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _section(
                        'Expense breakdown',
                        expenseCategories.map((item) {
                          final category =
                              item['category']?.toString() ?? 'Other';
                          return _row(
                            category.replaceAll('_', ' '),
                            _money(item['amount']),
                          );
                        }).toList(),
                      ),
                      _section(
                        'Payments received',
                        payments.map((item) {
                          final method =
                              item['method']?.toString() ?? 'Other';
                          return _row(
                            method.replaceAll('_', ' '),
                            _money(item['amount']),
                          );
                        }).toList(),
                      ),
                      _section(
                        'Top-selling products',
                        products.map((item) {
                          final name =
                              item['name']?.toString() ?? 'Product';
                          final quantity = _number(item['quantity']);
                          return _row(
                            name,
                            '${quantity.toStringAsFixed(3)} units',
                          );
                        }).toList(),
                      ),
                      _section(
                        'Inventory position',
                        [
                          _row(
                            'Stock value at cost',
                            _money(inventory['stockValueAtCost']),
                          ),
                          _row(
                            'Low-stock records',
                            '${inventory['lowStockCount'] ?? 0}',
                          ),
                          _row(
                            'Inventory records',
                            '${inventory['productRecords'] ?? 0}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '* Operating balance is an estimate of sales minus recorded expenses. It is not net profit or a cash balance. Stock value reflects current inventory at cost, not historical stock for the selected report period.',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
