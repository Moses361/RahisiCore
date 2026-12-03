import 'package:flutter/material.dart';

import 'core/network/api_client.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/businesses/data/businesses_service.dart';
import 'features/businesses/presentation/business_selection_screen.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/products/data/products_service.dart';
import 'features/inventory/data/inventory_service.dart';
import 'features/admin/data/admin_service.dart';
import 'features/admin/presentation/admin_console_screen.dart';
import 'features/suppliers/data/suppliers_service.dart';
import 'features/purchasing/data/purchasing_service.dart';
import 'features/sales/data/sales_service.dart';
import 'features/customers/data/customers_service.dart';
import 'features/expenses/data/expenses_service.dart';
import 'features/stocktakes/data/stocktakes_service.dart';
import 'features/stock_transfers/data/stock_transfers_service.dart';
import 'features/reports/data/reports_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RahisiCoreApp());
}

class RahisiCoreApp extends StatelessWidget {
  const RahisiCoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    final tokenStorage = TokenStorage();
    final apiClient = ApiClient(tokenStorage);
    final authService = AuthService(apiClient, tokenStorage);
    final businessesService = BusinessesService(apiClient);
    final productsService = ProductsService(apiClient);
    final inventoryService = InventoryService(apiClient);
    final adminService = AdminService(apiClient);
    final suppliersService = SuppliersService(apiClient);
    final purchasingService = PurchasingService(apiClient);
    final salesService = SalesService(apiClient);
    final customersService = CustomersService(apiClient);
    final expensesService = ExpensesService(apiClient);
    final stocktakesService = StocktakesService(apiClient);
    final stockTransfersService = StockTransfersService(apiClient);
    final reportsService = ReportsService(apiClient);

    return MaterialApp(
      title: 'RahisiCore',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AppStartup(
        authService: authService,
        businessesService: businessesService,
        productsService: productsService,
        inventoryService: inventoryService,
        adminService: adminService,
        suppliersService: suppliersService,
        purchasingService: purchasingService,
        salesService: salesService,
        customersService: customersService,
        expensesService: expensesService,
        stocktakesService: stocktakesService,
        stockTransfersService: stockTransfersService,
        reportsService: reportsService,
      ),
    );
  }
}

class AppStartup extends StatefulWidget {
  final AuthService authService;
  final BusinessesService businessesService;
  final ProductsService productsService;
  final InventoryService inventoryService;
  final AdminService adminService;
  final SuppliersService suppliersService;
  final PurchasingService purchasingService;
  final SalesService salesService;
  final CustomersService customersService;
  final ExpensesService expensesService;
  final StocktakesService stocktakesService;
  final StockTransfersService stockTransfersService;
  final ReportsService reportsService;

  const AppStartup({
    super.key,
    required this.authService,
    required this.businessesService,
    required this.productsService,
    required this.inventoryService,
    required this.adminService,
    required this.suppliersService,
    required this.purchasingService,
    required this.salesService,
    required this.customersService,
    required this.expensesService,
    required this.stocktakesService,
    required this.stockTransfersService,
    required this.reportsService,
  });

  @override
  State<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends State<AppStartup> {
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _business;
  Map<String, dynamic>? _branch;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = await widget.authService.restoreSession();

      if (!mounted) return;

      setState(() {
        _user = user;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _user = null;
        _isLoading = false;
      });
    }
  }

  void _switchBusiness() {
    setState(() {
      _business = null;
      _branch = null;
    });
  }

  Future<void> _logout() async {
    await widget.authService.logout();
    if (!mounted) return;
    setState(() {
      _user = null;
      _business = null;
      _branch = null;
    });
  }

  void _onLoginSuccess(Map<String, dynamic> user) {
    setState(() => _user = user);
  }

  void _onBusinessSelected(
    Map<String, dynamic> business,
    Map<String, dynamic> branch,
  ) {
    setState(() {
      _business = business;
      _branch = branch;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_user == null) {
      return LoginScreen(
        authService: widget.authService,
        onLoginSuccess: _onLoginSuccess,
      );
    }

    if (_user?['platformRole'] == 'SUPER_ADMIN') {
      return AdminConsoleScreen(
        service: widget.adminService,
        onLogout: _logout,
      );
    }

    if (_business == null || _branch == null) {
      return BusinessSelectionScreen(
        businessesService: widget.businessesService,
        onSelected: _onBusinessSelected,
      );
    }

    return DashboardScreen(
      business: _business!,
      branch: _branch!,
      productsService: widget.productsService,
      inventoryService: widget.inventoryService,
      suppliersService: widget.suppliersService,
      purchasingService: widget.purchasingService,
      salesService: widget.salesService,
      customersService: widget.customersService,
      expensesService: widget.expensesService,
      stocktakesService: widget.stocktakesService,
      stockTransfersService: widget.stockTransfersService,
      businessesService: widget.businessesService,
      reportsService: widget.reportsService,
      onLogout: _logout,
      onSwitchBusiness: _switchBusiness,
    );
  }
}
