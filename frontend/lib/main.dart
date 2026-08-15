import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/core/router/app_router.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Stripe with publishable key
  Stripe.publishableKey = ApiConstants.stripePublishableKey;
  await Stripe.instance.applySettings();

  debugPrint('=====================================================');
  debugPrint('FLUTTER API BASE URL IN USE: ${ApiConstants.baseUrl}');
  debugPrint('=====================================================');

  runApp(
    const ProviderScope(child: TLApp()),
  );
}

class TLApp extends StatelessWidget {
  const TLApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'T&L – Tenant & Landlord',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.root,
      routes: AppRouter.routes,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
