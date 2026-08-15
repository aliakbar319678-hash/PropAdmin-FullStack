import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';

class AppNavigator {
  AppNavigator._();

  static void pop<T extends Object?>(BuildContext context, [T? result]) {
    Navigator.of(context).pop(result);
  }

  static Future<T?> pushNamed<T extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
  }) {
    return Navigator.of(context).pushNamed<T>(routeName, arguments: arguments);
  }

  static Future<T?> pushReplacementNamed<T extends Object?, TO extends Object?>(
    BuildContext context,
    String routeName, {
    TO? result,
    Object? arguments,
  }) {
    return Navigator.of(context).pushReplacementNamed<T, TO>(
      routeName,
      result: result,
      arguments: arguments,
    );
  }

  static Future<T?> pushNamedAndRemoveUntil<T extends Object?>(
    BuildContext context,
    String newRouteName,
    bool Function(Route<dynamic>) predicate, {
    Object? arguments,
  }) {
    return Navigator.of(context).pushNamedAndRemoveUntil<T>(
      newRouteName,
      predicate,
      arguments: arguments,
    );
  }

  // ── Typed Navigation Helpers ───────────────────────────────────────────────
  static void toWelcome(BuildContext context) =>
      pushNamed(context, AppRoutes.welcome);

  static void toLogin(BuildContext context) =>
      pushNamed(context, AppRoutes.login);

  static void toRegister(BuildContext context) =>
      pushNamed(context, AppRoutes.register);

  static void toRoleSelection(BuildContext context) =>
      pushNamedAndRemoveUntil(context, AppRoutes.roleSelection, (r) => false);

  static void toTenantHome(BuildContext context) =>
      pushReplacementNamed(context, AppRoutes.home);

  static void toLandlordHome(BuildContext context) =>
      pushNamedAndRemoveUntil(context, AppRoutes.landlordHome, (r) => false);

  static void toVendorHome(BuildContext context) =>
      pushNamedAndRemoveUntil(context, AppRoutes.vendorHome, (r) => false);

  static void toPropertyDetails(BuildContext context, {Object? arguments}) =>
      pushNamed(context, AppRoutes.propertyDetails, arguments: arguments);

  static void toLandlordPropertyDetails(BuildContext context, {Object? arguments}) =>
      pushNamed(context, AppRoutes.landlordPropertyDetails, arguments: arguments);

  static void toLandlordLeaseDetail(BuildContext context, {Object? arguments}) =>
      pushNamed(context, AppRoutes.landlordLeaseDetail, arguments: arguments);

  static void toChatDetail(BuildContext context, {Object? arguments}) =>
      pushNamed(context, AppRoutes.chatDetail, arguments: arguments);

  static void toNotifications(BuildContext context) =>
      pushNamed(context, AppRoutes.notifications);

  static void toFilter(BuildContext context) =>
      pushNamed(context, AppRoutes.filter);

  static void toSupportChat(BuildContext context) =>
      pushNamed(context, AppRoutes.supportChat);
}
