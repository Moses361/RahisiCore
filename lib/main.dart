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

  const AppStartup({
    super.key,
    required this.authService,
    required this.businessesService,
    required this.productsService,
    required this.inventoryService,
    required this.adminService,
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
    );
  }
}
