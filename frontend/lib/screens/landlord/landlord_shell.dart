import 'dart:async';
import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/provider/landlord_provider.dart';
import 'package:tenant_and_landlord_application/screens/landlord/portfolio_dashboard_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/property_portfolio_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/tenant_directory_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/landlord_applications_screen.dart';
import 'package:tenant_and_landlord_application/screens/profile_screen.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_bottom_navigation_bar.dart';

class LandlordShell extends ConsumerStatefulWidget {
  final int initialIndex;

  const LandlordShell({super.key, this.initialIndex = 0});

  @override
  ConsumerState<LandlordShell> createState() => _LandlordShellState();
}

class _LandlordShellState extends ConsumerState<LandlordShell> {
  late int _currentIndex;

  final List<Widget> _pages = const [
    PortfolioDashboardScreen(),
    PropertyPortfolioScreen(),
    TenantDirectoryScreen(),
    LandlordApplicationsScreen(),
    ProfileScreen(),
  ];

  Timer? _statusTimer;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(landlordProvider.notifier).initialize();
      }
    });

    _statusTimer = Timer.periodic(const Duration(seconds: 60), (_) async {
      if (!mounted) return;
      try {
        final res = await ApiClient().dio.get('/auth/me');
        if (res.statusCode == 200 && mounted) {
          final data = res.data['data'];
          if (data['kyc_status'] == 'suspended' || data['is_active'] == false) {
            _statusTimer?.cancel();
            Navigator.pushNamedAndRemoveUntil(context, '/account_suspended', (r) => false);
          }
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: AppColors.primary),
              child: Text('Landlord Menu', style: TextStyle(color: Colors.white, fontSize: 24)),
            ),
            ListTile(
              leading: const Icon(Icons.payment),
              title: const Text('Billing & Subscription'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/landlord_billing');
              },
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.white,
        selectedItemColor: AppColors.secondary,
        unselectedItemColor: AppColors.textHint,
        selectedFontSize: 10.0,
        unselectedFontSize: 9.0,
        elevation: 12,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.apartment_outlined), activeIcon: Icon(Icons.apartment_rounded), label: 'Properties'),
          BottomNavigationBarItem(icon: Icon(Icons.people_outline_rounded), activeIcon: Icon(Icons.people_rounded), label: 'Tenants'),
          BottomNavigationBarItem(icon: Icon(Icons.build_outlined), activeIcon: Icon(Icons.build_rounded), label: 'Maintenance'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), activeIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
