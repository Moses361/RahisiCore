import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../data/expenses_service.dart';

class ExpensesScreen extends StatefulWidget {
  final ExpensesService service;
  final String businessId;
  final String branchId;

  const ExpensesScreen({
    super.key,
    required this.service,
    required this.businessId,
    required this.branchId,
  });

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final _searchController = TextEditingController();

  List<Map<String, dynamic>> _expenses = [];
  Map<String, dynamic> _summary = {};
  String? _categoryFilter;
  DateTime? _from;
  DateTime? _to;
  bool _loading = true;

  static const _categories = [
    'RENT',
    'UTILITIES',
    'SALARIES',
    'TRANSPORT',
    'SUPPLIES',
    'MARKETING',
    'MAINTENANCE',
    'TAXES',
    'OTHER',
  ];

  static const _paymentMethods = [
    'CASH',
    'MOBILE_MONEY',
    'CARD',
    'BANK_TRANSFER',
  ];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  String _label(String value) {
    return value
        .split('_')
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0]}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  double _number(dynamic value) =>
      double.tryParse(value?.toString() ?? '') ?? 0;

  String _money(dynamic value) => _number(value).toStringAsFixed(2);

  Future<void> _loadExpenses() async {
    setState(() => _loading = true);

    try {
      final results = await Future.wait([
        widget.service.getExpenses(
          widget.businessId,
          search: _searchController.text,
          category: _categoryFilter,
          from: _from == null ? null : _date(_from!),
          to: _to == null ? null : _date(_to!),
        ),
        widget.service.getSummary(
          widget.businessId,
          category: _categoryFilter,
          from: _from == null ? null : _date(_from!),
          to: _to == null ? null : _date(_to!),
        ),
      ]);

      if (!mounted) return;

      setState(() {
        _expenses = results[0] as List<Map<String, dynamic>>;
        _summary = results[1] as Map<String, dynamic>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not load expenses.')));
    }
  }

  Future<void> _pickDate({required bool start}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (start ? _from : _to) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked == null || !mounted) return;

    setState(() {
      if (start) {
        _from = picked;
        if (_to != null && _from!.isAfter(_to!)) _to = null;
      } else {
        _to = picked;
        if (_from != null && _to!.isBefore(_from!)) _from = null;
      }
    });

    await _loadExpenses();
  }

  Future<void> _showExpenseForm({Map<String, dynamic>? expense}) async {
    final description = TextEditingController(
      text: expense?['description']?.toString() ?? '',
    );
    final amount = TextEditingController(
      text: expense?['amount']?.toString() ?? '',
    );
    final reference = TextEditingController(
      text: expense?['reference']?.toString() ?? '',
    );
    final notes = TextEditingController(
      text: expense?['notes']?.toString() ?? '',
    );

    String category = expense?['category']?.toString() ?? 'OTHER';
    String payment = expense?['paymentMethod']?.toString() ?? 'CASH';
    DateTime selectedDate = expense?['expenseDate'] != null
        ? DateTime.tryParse(expense!['expenseDate'].toString()) ??
              DateTime.now()
        : DateTime.now();

    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(expense == null ? 'Record expense' : 'Edit expense'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: description,
                      maxLength: 200,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter a description'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      items: _categories
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(_label(value)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => category = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: amount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final number = double.tryParse(value ?? '');
                        return number == null || number <= 0
                            ? 'Enter a valid amount'
                            : null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: payment,
                      decoration: const InputDecoration(
                        labelText: 'Payment method',
                        border: OutlineInputBorder(),
                      ),
                      items: _paymentMethods
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(_label(value)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => payment = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      icon: const Icon(Icons.calendar_today),
                      label: Text('Date: ${_date(selectedDate)}'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: reference,
                      decoration: const InputDecoration(
                        labelText: 'Reference (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: notes,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Notes (optional)',
                        border: OutlineInputBorder(),
                      ),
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
                        final expenseDate = selectedDate.toIso8601String();

                        if (expense == null) {
                          await widget.service.createExpense(
                            businessId: widget.businessId,
                            description: description.text,
                            category: category,
                            amount: double.parse(amount.text),
                            paymentMethod: payment,
                            branchId: widget.branchId,
                            expenseDate: expenseDate,
                            reference: reference.text,
                            notes: notes.text,
                          );
                        } else {
                          await widget.service.updateExpense(
                            businessId: widget.businessId,
                            expenseId: expense['id'].toString(),
                            description: description.text,
                            category: category,
                            amount: double.parse(amount.text),
                            paymentMethod: payment,
                            expenseDate: expenseDate,
                            reference: reference.text,
                            notes: notes.text,
                          );
                        }

                        if (!mounted) return;
                        Navigator.pop(dialogContext);
                        await _loadExpenses();

                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              expense == null
                                  ? 'Expense recorded.'
                                  : 'Expense updated.',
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
                            content: Text(message ?? 'Could not save expense.'),
                          ),
                        );
                      } catch (_) {
                        setDialogState(() => saving = false);
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(
                            content: Text('Could not save expense.'),
                          ),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save expense'),
            ),
          ],
        ),
      ),
    );

    description.dispose();
    amount.dispose();
    reference.dispose();
    notes.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _money(_summary['totalAmount'] ?? 0);
    final count = _summary['expenseCount'] ?? 0;
    final breakdown = (_summary['byCategory'] as List? ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showExpenseForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadExpenses,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total expenses',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      total,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('$count recorded expenses'),
                  ],
                ),
              ),
            ),
            if (breakdown.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Spending by category',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...breakdown.map(
                (item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_label(item['category'].toString())),
                  subtitle: Text('${item['expenseCount']} expenses'),
                  trailing: Text(
                    _money(item['totalAmount']),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search expenses...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: _loadExpenses,
                  icon: const Icon(Icons.arrow_forward),
                ),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _loadExpenses(),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _categoryFilter,
              decoration: const InputDecoration(
                labelText: 'Filter category',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All categories'),
                ),
                ..._categories.map(
                  (value) => DropdownMenuItem<String?>(
                    value: value,
                    child: Text(_label(value)),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _categoryFilter = value);
                _loadExpenses();
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(start: true),
                    icon: const Icon(Icons.calendar_today),
                    label: Text(
                      _from == null ? 'From date' : _date(_from!),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(start: false),
                    icon: const Icon(Icons.event),
                    label: Text(
                      _to == null ? 'To date' : _date(_to!),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Clear date filters',
                  onPressed: _from == null && _to == null
                      ? null
                      : () {
                          setState(() {
                            _from = null;
                            _to = null;
                          });
                          _loadExpenses();
                        },
                  icon: const Icon(Icons.clear),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Expense records',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_expenses.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: Text('No expenses found.')),
              )
            else
              ..._expenses.map((expense) {
                final date = DateTime.tryParse(
                  expense['expenseDate']?.toString() ?? '',
                );
                return Card(
                  child: ListTile(
                    onTap: () => _showExpenseForm(expense: expense),
                    leading: const CircleAvatar(
                      child: Icon(Icons.receipt_long),
                    ),
                    title: Text(
                      expense['description']?.toString() ?? 'Expense',
                    ),
                    subtitle: Text(
                      '${_label(expense['category'].toString())} • '
                      '${date == null ? '' : _date(date)}\n'
                      '${_label(expense['paymentMethod'].toString())}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      _money(expense['amount']),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
