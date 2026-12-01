import 'package:flutter/material.dart';

import '../data/admin_service.dart';

class AdminConsoleScreen extends StatefulWidget {
  final AdminService service;
  final VoidCallback onLogout;

  const AdminConsoleScreen({
    super.key,
    required this.service,
    required this.onLogout,
  });

  @override
  State<AdminConsoleScreen> createState() => _AdminConsoleScreenState();
}

class _AdminConsoleScreenState extends State<AdminConsoleScreen> {
  static const bg = Color(0xFF101714);
  static const panel = Color(0xFF19231E);
  static const green = Color(0xFF50C99A);

  Map<String, dynamic>? summary;
  List<dynamic> customers = [];
  List<dynamic> businesses = [];
  List<dynamic> auditLogs = [];
  bool loading = true;
  String error = '';
  String section = 'Overview';
  final search = TextEditingController();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final results = await Future.wait([
        widget.service.getSummary(),
        widget.service.getCustomers(),
        widget.service.getBusinesses(),
        widget.service.getAuditLogs(),
      ]);
      if (!mounted) return;
      setState(() {
        summary = results[0] as Map<String, dynamic>;
        customers = results[1] as List<dynamic>;
        businesses = results[2] as List<dynamic>;
        auditLogs = results[3] as List<dynamic>;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = 'Unable to load dashboard. Check your connection and access.';
        loading = false;
      });
    }
  }

  Future<void> searchRecords() async {
    setState(() => loading = true);
    try {
      final q = search.text.trim();
      final results = await Future.wait([
        widget.service.getCustomers(search: q),
        widget.service.getBusinesses(search: q),
      ]);
      if (!mounted) return;
      setState(() {
        customers = results[0];
        businesses = results[1];
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'Search failed. Please try again.';
      });
    }
  }

  Widget metric(
    String label,
    String value,
    IconData icon, {
    Color color = green,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(height: 18),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(color: Colors.white60)),
        ],
      ),
    );
  }

  Widget navigation(String label, IconData icon) {
    final selected = section == label;
    return ListTile(
      selected: selected,
      selectedTileColor: green.withValues(alpha: .12),
      leading: Icon(icon, color: selected ? green : Colors.white60),
      title: Text(
        label,
        style: TextStyle(color: selected ? green : Colors.white70),
      ),
      onTap: () => setState(() => section = label),
    );
  }

  Widget status(String value) {
    final color = switch (value.toUpperCase()) {
      'ACTIVE' => green,
      'TRIAL' => Colors.lightBlueAccent,
      'DUE_SOON' || 'GRACE' => Colors.orangeAccent,
      'EXPIRED' || 'SUSPENDED' => Colors.redAccent,
      _ => Colors.white54,
    };
    return Text(
      value.replaceAll('_', ' '),
      style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
    );
  }

  Future<void> showCustomerDetails(Map<String, dynamic> customer) async {
    try {
      final details = await widget.service.getCustomerDetails(
        customer['id'].toString(),
      );
      if (!mounted) return;

      final sessions = List<dynamic>.from(details['sessions'] as List? ?? []);

      await showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: panel,
          title: Text(
            '${details['fullName'] ?? customer['fullName'] ?? 'Customer'}',
            style: const TextStyle(color: Colors.white),
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${details['email'] ?? customer['email'] ?? ''}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'CUSTOMER SESSIONS',
                    style: TextStyle(color: green, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (sessions.isEmpty)
                    const Text(
                      'No sessions found.',
                      style: TextStyle(color: Colors.white54),
                    ),
                  ...sessions.map((raw) {
                    final session = Map<String, dynamic>.from(raw as Map);
                    final sessionId = session['id']?.toString() ?? '';
                    final active =
                        session['revokedAt'] == null &&
                        DateTime.tryParse('${session['expiresAt']}')
                                ?.isAfter(DateTime.now()) ==
                            true;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${session['deviceInfo'] ?? session['userAgent'] ?? 'Device session'}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      subtitle: Text(
                        active ? 'Active' : 'Inactive',
                        style: TextStyle(
                          color: active ? green : Colors.white38,
                        ),
                      ),
                      trailing: active
                          ? IconButton(
                              tooltip: 'Revoke session',
                              icon: const Icon(
                                Icons.block,
                                color: Colors.redAccent,
                              ),
                              onPressed: () async {
                                try {
                                  await widget.service.revokeSession(
                                    customer['id'].toString(),
                                    sessionId,
                                  );
                                  if (!dialogContext.mounted) return;
                                  Navigator.pop(dialogContext);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Customer session revoked.',
                                      ),
                                    ),
                                  );
                                  await load();
                                } catch (_) {
                                  if (!dialogContext.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Could not revoke session.',
                                      ),
                                    ),
                                  );
                                }
                              },
                            )
                          : null,
                    );
                  }),
                ],
              ),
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
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load customer details.')),
      );
    }
  }

  Future<void> extendBusiness(Map<String, dynamic> business) async {
    final daysController = TextEditingController(text: '30');
    final days = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: panel,
        title: const Text(
          'Extend subscription',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: daysController,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Additional days',
            labelStyle: TextStyle(color: Colors.white60),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(daysController.text);
              if (value != null && value >= 1 && value <= 3650) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: const Text('Extend'),
          ),
        ],
      ),
    );
    daysController.dispose();
    if (days == null || !mounted) return;

    try {
      await widget.service.extendSubscription(business['id'].toString(), days);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Subscription extended by $days days.')),
      );
      await load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Subscription extension failed.')),
      );
    }
  }

  Future<void> changeBusinessStatus(
    Map<String, dynamic> business, {
    required bool suspend,
  }) async {
    final name = business['name']?.toString() ?? 'this business';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: panel,
        title: Text(
          suspend ? 'Suspend business?' : 'Restore business?',
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          suspend
              ? 'This will prevent $name from making changes.'
              : 'Restore access for $name?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(suspend ? 'Suspend' : 'Restore'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      if (suspend) {
        await widget.service.suspendBusiness(business['id'].toString());
      } else {
        await widget.service.restoreBusiness(business['id'].toString());
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(suspend ? 'Business suspended.' : 'Business restored.'),
        ),
      );
      await load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Business action failed.')));
    }
  }

  Widget recordList() {
    if (section == 'Audit Logs') {
      if (auditLogs.isEmpty) {
        return const Padding(
          padding: EdgeInsets.all(28),
          child: Text(
            'No audit records found.',
            style: TextStyle(color: Colors.white54),
          ),
        );
      }
      return Column(
        children: auditLogs.map((raw) {
          final log = Map<String, dynamic>.from(raw as Map);
          return ListTile(
            leading: const Icon(Icons.history, color: green),
            title: Text(
              '${log['action'] ?? 'Platform action'}',
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              '${log['createdAt'] ?? ''}  •  ${log['actor']?['email'] ?? log['actorUserId'] ?? ''}',
              style: const TextStyle(color: Colors.white54),
            ),
          );
        }).toList(),
      );
    }

    final isCustomers = section == 'Customers';
    final records = isCustomers ? customers : businesses;
    if (records.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Text(
          'No records found.',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: records.length,
      separatorBuilder: (_, _) => const Divider(color: Colors.white10),
      itemBuilder: (context, index) {
        final item = Map<String, dynamic>.from(records[index] as Map);
        final business = isCustomers
            ? ((item['businesses'] as List?)?.isNotEmpty == true
                  ? Map<String, dynamic>.from(item['businesses'][0] as Map)
                  : null)
            : item;

        final name = isCustomers
            ? (item['fullName'] ?? 'Unnamed customer').toString()
            : (item['name'] ?? 'Unnamed business').toString();
        final subtitle = isCustomers
            ? (item['email'] ?? '').toString()
            : (item['customer']?['email'] ?? '').toString();
        final state =
            business?['subscriptionStatus']?.toString() ?? 'NO BUSINESS';

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 5,
          ),
          title: Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(color: Colors.white54),
          ),
          trailing: isCustomers
              ? IconButton(
                  tooltip: 'Customer details and sessions',
                  icon: const Icon(
                    Icons.manage_accounts_outlined,
                    color: green,
                  ),
                  onPressed: () => showCustomerDetails(item),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    status(state),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white70),
                      color: panel,
                      onSelected: (action) {
                        if (action == 'extend') extendBusiness(item);
                        if (action == 'suspend') {
                          changeBusinessStatus(item, suspend: true);
                        }
                        if (action == 'restore') {
                          changeBusinessStatus(item, suspend: false);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'extend',
                          child: Text('Extend subscription'),
                        ),
                        if (state != 'SUSPENDED')
                          const PopupMenuItem(
                            value: 'suspend',
                            child: Text('Suspend business'),
                          ),
                        if (state == 'SUSPENDED')
                          const PopupMenuItem(
                            value: 'restore',
                            child: Text('Restore business'),
                          ),
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final subs = Map<String, dynamic>.from(
      summary?['subscriptions'] as Map? ?? {},
    );

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              Container(
                width: 235,
                color: panel,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(22),
                      child: Text(
                        'RahisiCore',
                        style: TextStyle(
                          color: green,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 22),
                      child: Text(
                        'PLATFORM OWNER',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 11,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    navigation('Overview', Icons.dashboard_outlined),
                    navigation('Customers', Icons.people_outline),
                    navigation('Businesses', Icons.store_outlined),
                    navigation('Audit Logs', Icons.history),
                    const Spacer(),
                    ListTile(
                      leading: const Icon(Icons.logout, color: Colors.white60),
                      title: const Text(
                        'Sign out',
                        style: TextStyle(color: Colors.white70),
                      ),
                      onTap: widget.onLogout,
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
                    child: Row(
                      children: [
                        if (!wide)
                          const Icon(Icons.admin_panel_settings, color: green),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            section,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: load,
                          icon: const Icon(
                            Icons.refresh,
                            color: Colors.white70,
                          ),
                        ),
                        if (!wide)
                          IconButton(
                            onPressed: widget.onLogout,
                            icon: const Icon(
                              Icons.logout,
                              color: Colors.white70,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!wide)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          for (final item in [
                            'Overview',
                            'Customers',
                            'Businesses',
                            'Audit Logs',
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(item),
                                selected: section == item,
                                onSelected: (_) =>
                                    setState(() => section = item),
                              ),
                            ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: loading
                        ? const Center(
                            child: CircularProgressIndicator(color: green),
                          )
                        : error.isNotEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  error,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: load,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: load,
                            child: ListView(
                              padding: const EdgeInsets.all(22),
                              children: [
                                if (section == 'Overview') ...[
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final count = constraints.maxWidth > 900
                                          ? 4
                                          : constraints.maxWidth > 520
                                          ? 2
                                          : 1;
                                      return GridView.count(
                                        crossAxisCount: count,
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        crossAxisSpacing: 14,
                                        mainAxisSpacing: 14,
                                        childAspectRatio: count == 1
                                            ? 2.4
                                            : 1.45,
                                        children: [
                                          metric(
                                            'Total customers',
                                            '${summary?['totalCustomers'] ?? 0}',
                                            Icons.people_outline,
                                          ),
                                          metric(
                                            'Total businesses',
                                            '${summary?['totalBusinesses'] ?? 0}',
                                            Icons.store_outlined,
                                          ),
                                          metric(
                                            'Online users',
                                            '${summary?['onlineUsers'] ?? 0}',
                                            Icons.people_alt_outlined,
                                            color: Colors.lightBlueAccent,
                                          ),
                                          metric(
                                            'Operational businesses',
                                            '${summary?['operationalBusinesses'] ?? 0}',
                                            Icons.verified_outlined,
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 28),
                                  const Text(
                                    'SUBSCRIPTION OVERVIEW',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      for (final entry in subs.entries)
                                        Chip(
                                          backgroundColor: panel,
                                          label: Text(
                                            '${entry.key.toUpperCase()}: ${entry.value}',
                                            style: const TextStyle(
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 26),
                                  const Text(
                                    'RECENT BUSINESSES',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  ...businesses.take(5).map((e) {
                                    final b = Map<String, dynamic>.from(
                                      e as Map,
                                    );
                                    return ListTile(
                                      title: Text(
                                        '${b['name']}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${b['customer']?['email'] ?? ''}',
                                        style: const TextStyle(
                                          color: Colors.white54,
                                        ),
                                      ),
                                      trailing: status(
                                        '${b['subscriptionStatus'] ?? ''}',
                                      ),
                                    );
                                  }),
                                ] else ...[
                                  TextField(
                                    controller: search,
                                    onSubmitted: (_) => searchRecords(),
                                    style: const TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Search ${section.toLowerCase()}...',
                                      hintStyle: const TextStyle(
                                        color: Colors.white38,
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.search,
                                        color: Colors.white54,
                                      ),
                                      suffixIcon: IconButton(
                                        onPressed: searchRecords,
                                        icon: const Icon(
                                          Icons.arrow_forward,
                                          color: green,
                                        ),
                                      ),
                                      filled: true,
                                      fillColor: panel,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  recordList(),
                                ],
                              ],
                            ),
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
