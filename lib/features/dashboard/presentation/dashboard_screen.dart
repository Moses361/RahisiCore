import 'package:flutter/material.dart';

import '../../products/data/products_service.dart';
import '../../products/presentation/products_screen.dart';
import '../../inventory/data/inventory_service.dart';
import '../../inventory/presentation/inventory_screen.dart';

class DashboardScreen extends StatefulWidget {
  final Map<String, dynamic> business;
  final Map<String, dynamic> branch;
  final ProductsService productsService;
  final InventoryService inventoryService;

  const DashboardScreen({
    super.key,
    required this.business,
    required this.branch,
    required this.productsService,
    required this.inventoryService,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;

  static const destinations = [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2),
      label: 'Products',
    ),
    NavigationDestination(
      icon: Icon(Icons.warehouse_outlined),
      selectedIcon: Icon(Icons.warehouse),
      label: 'Inventory',
    ),
    NavigationDestination(
      icon: Icon(Icons.point_of_sale_outlined),
      selectedIcon: Icon(Icons.point_of_sale),
      label: 'Sales',
    ),
    NavigationDestination(
      icon: Icon(Icons.bar_chart_outlined),
      selectedIcon: Icon(Icons.bar_chart),
      label: 'Reports',
    ),
  ];

  static const pageTitles = ['RahisiCore', 'Products', 'Inventory', 'Sales', 'Reports'];

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardHome(business: widget.business, branch: widget.branch),
      ProductsScreen(
        productsService: widget.productsService,
        businessId: widget.business['id'].toString(),
      ),
      InventoryScreen(
        inventoryService: widget.inventoryService,
        productsService: widget.productsService,
        businessId: widget.business['id'].toString(),
        branchId: widget.branch['id'].toString(),
      ),
      const ModulePlaceholder(
        title: 'Sales and POS',
        description: 'Record sales, manage transactions and generate receipts.',
        icon: Icons.point_of_sale_outlined,
      ),
      const ModulePlaceholder(
        title: 'Business reports',
        description:
            'Monitor sales, inventory, expenses and business performance.',
        icon: Icons.bar_chart_outlined,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2EF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.storefront,
                color: Color(0xFF087F75),
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              pageTitles[selectedIndex],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              backgroundColor: Color(0xFFE0F2EF),
              child: Icon(Icons.person, color: Color(0xFF087F75)),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        destinations: destinations,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
      ),
    );
  }
}

class DashboardHome extends StatelessWidget {
  final Map<String, dynamic> business;
  final Map<String, dynamic> branch;

  const DashboardHome({
    super.key,
    required this.business,
    required this.branch,
  });

  @override
  Widget build(BuildContext context) {
    final businessName = business['name']?.toString() ?? 'My Business';

    final branchName = branch['name']?.toString() ?? 'Main Branch';

    final industry = business['industry']?.toString() ?? 'General Business';

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 700;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome to RahisiCore',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172B3A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your business operations, all in one place.',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 20),

              // Selected business and branch
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF087F75),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.store, color: Colors.white, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'My Business',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            businessName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$branchName • $industry',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.check_circle_outline, color: Colors.white),
                  ],
                ),
              ),

              const SizedBox(height: 25),
              const Text(
                "Today's overview",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              GridView.count(
                crossAxisCount: wide ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: wide ? 1.35 : 1.25,
                children: const [
                  MetricCard(
                    title: "Today's sales",
                    value: 'KSh 0.00',
                    icon: Icons.payments_outlined,
                    color: Color(0xFF087F75),
                  ),
                  MetricCard(
                    title: 'Products',
                    value: '0',
                    icon: Icons.inventory_2_outlined,
                    color: Color(0xFF547568),
                  ),
                  MetricCard(
                    title: 'Low stock',
                    value: '0',
                    icon: Icons.warning_amber_outlined,
                    color: Color(0xFFC1844B),
                  ),
                  MetricCard(
                    title: 'Transactions',
                    value: '0',
                    icon: Icons.receipt_long_outlined,
                    color: Color(0xFF68766A),
                  ),
                ],
              ),

              const SizedBox(height: 25),
              const Text(
                'Quick actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  QuickAction(
                    label: 'Add product',
                    icon: Icons.add_box_outlined,
                    onTap: () => _showComingSoon(context, 'Product management'),
                  ),
                  QuickAction(
                    label: 'New sale',
                    icon: Icons.point_of_sale,
                    onTap: () => _showComingSoon(context, 'Sales'),
                  ),
                  QuickAction(
                    label: 'Add purchase',
                    icon: Icons.shopping_cart_outlined,
                    onTap: () => _showComingSoon(context, 'Purchases'),
                  ),
                  QuickAction(
                    label: 'Stock taking',
                    icon: Icons.fact_check_outlined,
                    onTap: () => _showComingSoon(context, 'Stock taking'),
                  ),
                ],
              ),

              const SizedBox(height: 25),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent activity',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 20),
                    Center(
                      child: Column(
                        children: [
                          Icon(Icons.history, size: 38, color: Colors.black26),
                          SizedBox(height: 8),
                          Text(
                            'No transactions yet',
                            style: TextStyle(color: Colors.black54),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Your business activity will appear here.',
                            style: TextStyle(
                              color: Colors.black38,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),
              const Center(
                child: Text(
                  'RahisiCore • Business made simpler',
                  style: TextStyle(color: Colors.black38, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be implemented in the next stages.'),
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 25),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 19,
                ),
              ),
              Text(
                title,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const QuickAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF087F75),
        side: const BorderSide(color: Color(0xFFD8E4E2)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
    );
  }
}

class ModulePlaceholder extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;

  const ModulePlaceholder({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 65, color: const Color(0xFF087F75)),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 18),
            const Chip(label: Text('Coming in the next development stage')),
          ],
        ),
      ),
    );
  }
}
