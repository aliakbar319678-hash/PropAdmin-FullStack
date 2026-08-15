import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/router/app_navigator.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:tenant_and_landlord_application/provider/home_dashboard_provider.dart';
import 'package:tenant_and_landlord_application/provider/tenant_lease_provider.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_card.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_property_card.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_section_header.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;
    final pad = w * 0.05;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Header with Fine-Grained User Profile Selector ──
            const _HomeTopAppBar(),

            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async {
                  // Consumer-independent refresh
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Search Bar & Filter Chips ─────────────────
                      const _SearchAndFilterSection(),

                      Padding(
                        padding: EdgeInsets.all(pad),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── My Activity / Active Lease ────────────
                            TLSectionHeader(
                              title: 'My Activity',
                              actionLabel: 'My Applications',
                              onAction: () => AppNavigator.pushNamed(context, AppRoutes.tenantApplications),
                            ),
                            SizedBox(height: h * 0.015),
                            const _ActiveLeaseSection(),
                            SizedBox(height: h * 0.03),

                            // ── Recent Activity / Transactions ───────
                            const _RecentActivitySection(),

                            // ── Featured Listings ─────────────────────
                            TLSectionHeader(
                              title: 'Featured Listings',
                              subtitle: 'Curated properties based on your preference',
                              actionLabel: 'View all',
                              onAction: () => AppNavigator.pushReplacementNamed(context, AppRoutes.search),
                            ),
                            SizedBox(height: h * 0.015),
                            const _FeaturedListingsSection(),
                            SizedBox(height: h * 0.03),

                            // ── Saved Properties ──────────────────────
                            const TLSectionHeader(
                              title: 'Saved Properties',
                              subtitle: 'Keep track of homes you like',
                            ),
                            SizedBox(height: h * 0.015),
                            const _SavedPropertiesList(),
                            SizedBox(height: h * 0.02),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Top AppBar Component (Only rebuilds on profile changes) ──────────────────
class _HomeTopAppBar extends ConsumerWidget {
  const _HomeTopAppBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avatarUrl = ref.watch(homeDashboardProvider.select((s) => s.avatarUrl));
    final userName = ref.watch(homeDashboardProvider.select((s) => s.userName));
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;
    final pad = w * 0.05;

    return Container(
      color: AppColors.white,
      padding: EdgeInsets.symmetric(
        horizontal: pad,
        vertical: h * 0.015,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _showExitPortalDialog(context),
            child: CircleAvatar(
              radius: w * 0.05,
              backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
              backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
              child: avatarUrl.isEmpty ? Icon(Icons.person, size: w * 0.06, color: AppColors.secondary) : null,
            ),
          ),
          SizedBox(width: w * 0.025),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome Back,',
                style: TextStyle(
                  fontSize: w * 0.032,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                userName.isEmpty ? 'User' : userName,
                style: TextStyle(
                  fontSize: w * 0.048,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            icon: Icon(
              Icons.notifications_outlined,
              size: w * 0.065,
              color: AppColors.textPrimary,
            ),
            onPressed: () => AppNavigator.toNotifications(context),
          ),
        ],
      ),
    );
  }

  void _showExitPortalDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        title: const Text('Exit Tenant Portal', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Do you want to logout and switch to another portal?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ApiClient().clearToken();
              if (context.mounted) {
                AppNavigator.toRoleSelection(context);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Exit', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ── Search & Filter Section (Only rebuilds on filter chip click) ──────────────
class _SearchAndFilterSection extends ConsumerWidget {
  const _SearchAndFilterSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFilter = ref.watch(homeDashboardProvider.select((s) => s.selectedFilter));
    final notif = ref.read(homeDashboardProvider.notifier);
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;
    final pad = w * 0.05;

    return Container(
      color: AppColors.white,
      padding: EdgeInsets.fromLTRB(pad, 0, pad, h * 0.018),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => AppNavigator.pushNamed(context, AppRoutes.search),
            child: Container(
              height: h * 0.058,
              decoration: BoxDecoration(
                color: AppColors.inputBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  SizedBox(width: w * 0.04),
                  Icon(
                    Icons.search_rounded,
                    size: w * 0.05,
                    color: AppColors.textHint,
                  ),
                  SizedBox(width: w * 0.03),
                  Text(
                    'Search for your next home...',
                    style: TextStyle(
                      fontSize: w * 0.036,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: h * 0.015),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Price', 'Beds', 'Location'].map((label) {
                final isSelected = selectedFilter == label;
                final icon = label == 'Price'
                    ? Icons.attach_money_rounded
                    : label == 'Beds'
                        ? Icons.bed_outlined
                        : Icons.location_on_outlined;

                return Padding(
                  padding: EdgeInsets.only(right: w * 0.025),
                  child: GestureDetector(
                    onTap: () => notif.selectFilter(label),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: w * 0.04,
                        vertical: w * 0.022,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: w * 0.038,
                            color: isSelected ? AppColors.white : AppColors.textSecondary,
                          ),
                          SizedBox(width: w * 0.015),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: w * 0.033,
                              fontWeight: FontWeight.w500,
                              color: isSelected ? AppColors.white : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Active Lease Section ─────────────────────────────────────────────────────
class _ActiveLeaseSection extends ConsumerWidget {
  const _ActiveLeaseSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaseAsync = ref.watch(tenantLeaseProvider);
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return leaseAsync.when(
      data: (lease) {
        if (lease.leaseId.isEmpty) {
          return TLCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.home_work_outlined,
                  size: w * 0.12,
                  color: AppColors.primary.withValues(alpha: 0.8),
                ),
                SizedBox(height: h * 0.015),
                Text(
                  'No Active Rent Agreement',
                  style: TextStyle(
                    fontSize: w * 0.045,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: h * 0.01),
                Text(
                  'You currently don\'t have any active lease or rental agreements. Explore our properties to find your next home!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: w * 0.035,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: h * 0.02),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => AppNavigator.pushReplacementNamed(context, AppRoutes.search),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: EdgeInsets.symmetric(vertical: h * 0.015),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Explore Properties',
                      style: TextStyle(
                        fontSize: w * 0.038,
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          padding: EdgeInsets.all(w * 0.04),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('My Active Lease', style: TextStyle(color: Colors.white70, fontSize: w * 0.035)),
              SizedBox(height: h * 0.01),
              Text(
                '${lease.propertyName} - Unit ${lease.unitName}',
                style: TextStyle(color: Colors.white, fontSize: w * 0.045, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: h * 0.01),
              Text(
                'Rent: \$${lease.rentAmount.toStringAsFixed(0)} / month',
                style: TextStyle(color: Colors.white, fontSize: w * 0.035),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

// ── Recent Activity Section ──────────────────────────────────────────────────
class _RecentActivitySection extends ConsumerWidget {
  const _RecentActivitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final financeAsync = ref.watch(tenantFinanceProvider);
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return financeAsync.when(
      data: (finance) {
        final raw = finance['recentActivity'];
        if (raw == null || raw is! List || raw.isEmpty) {
          return const SizedBox.shrink();
        }
        final activityList = raw;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TLSectionHeader(
              title: 'Recent Transactions',
              actionLabel: 'View all',
              onAction: () => AppNavigator.pushNamed(context, AppRoutes.paymentHistory),
            ),
            SizedBox(height: h * 0.015),
            ...activityList.take(3).map((p) {
              final amt = p['amount_paid'] ?? p['amount_due'] ?? 0;
              final isLate = p['status'] == 'late';

              return TLCard(
                margin: EdgeInsets.only(bottom: h * 0.012),
                padding: EdgeInsets.all(w * 0.035),
                child: Row(
                  children: [
                    Container(
                      width: w * 0.1,
                      height: w * 0.1,
                      decoration: BoxDecoration(
                        color: isLate ? const Color(0xFFE74C3C).withValues(alpha: 0.1) : AppColors.secondary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isLate ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                        color: isLate ? const Color(0xFFE74C3C) : AppColors.secondary,
                        size: w * 0.05,
                      ),
                    ),
                    SizedBox(width: w * 0.03),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Rent Payment', style: TextStyle(fontSize: w * 0.038, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                          Text(p['created_at'] != null ? 'Paid on ${p['created_at'].toString().split('T')[0]}' : '', style: TextStyle(fontSize: w * 0.029, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Text(
                      '\$${double.parse(amt.toString()).toStringAsFixed(2)}',
                      style: TextStyle(fontSize: w * 0.04, fontWeight: FontWeight.w700, color: isLate ? const Color(0xFFE74C3C) : AppColors.textPrimary),
                    ),
                  ],
                ),
              );
            }),
            SizedBox(height: h * 0.02),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

// ── Featured Listings Section ────────────────────────────────────────────────
class _FeaturedListingsSection extends StatelessWidget {
  const _FeaturedListingsSection();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final h = size.height;

    return Column(
      children: [
        TLPropertyCard(
          imageUrl: 'https://images.unsplash.com/photo-1545324418-cc1a3fa10c00?w=800&q=80',
          title: 'Skyline Vista Residence',
          price: '\$4,500/mo',
          address: '1200 Broadway, New York, NY',
          beds: 3,
          baths: 2,
          sqft: 1450,
          status: 'Active',
          onTap: () => AppNavigator.toPropertyDetails(context),
        ),
        SizedBox(height: h * 0.018),
        TLPropertyCard(
          imageUrl: 'https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?w=800&q=80',
          title: 'The Brickwork Lofts',
          price: '\$2,800/mo',
          address: 'Brooklyn, NY',
          beds: 1,
          baths: 1,
          sqft: 780,
          status: 'Active',
          onTap: () => AppNavigator.toPropertyDetails(context),
        ),
      ],
    );
  }
}

// ── Saved Properties List ────────────────────────────────────────────────────
class _SavedPropertiesList extends StatelessWidget {
  const _SavedPropertiesList();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    final savedItems = [
      (
        'https://images.unsplash.com/photo-1484154218962-a197022b5858?w=200&q=80',
        'Cozy Studio Central',
        '\$2,100/mo',
        '1 Beds',
        '1 Baths',
      ),
      (
        'https://images.unsplash.com/photo-1416331108676-a22ccb276e35?w=200&q=80',
        'Garden View Manor',
        '\$3,400/mo',
        '2 Beds',
        '2 Baths',
      ),
      (
        'https://images.unsplash.com/photo-1486325212027-8081e485255e?w=200&q=80',
        'The Glass House',
        '\$5,200/mo',
        '3 Beds',
        '3 Baths',
      ),
    ];

    return Column(
      children: savedItems.map((p) {
        return TLCard(
          margin: EdgeInsets.only(bottom: h * 0.012),
          padding: EdgeInsets.zero,
          onTap: () => AppNavigator.toPropertyDetails(context),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
                child: Image.network(
                  p.$1,
                  width: w * 0.25,
                  height: w * 0.22,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: w * 0.25,
                    height: w * 0.22,
                    color: AppColors.inputBg,
                  ),
                ),
              ),
              SizedBox(width: w * 0.03),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: w * 0.03),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.$2,
                        style: TextStyle(
                          fontSize: w * 0.036,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        p.$3,
                        style: TextStyle(
                          fontSize: w * 0.033,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(Icons.bed_outlined, size: w * 0.035, color: AppColors.textHint),
                          const SizedBox(width: 3),
                          Text(p.$4, style: TextStyle(fontSize: w * 0.03, color: AppColors.textSecondary)),
                          SizedBox(width: w * 0.04),
                          Icon(Icons.bathtub_outlined, size: w * 0.035, color: AppColors.textHint),
                          const SizedBox(width: 3),
                          Text(p.$5, style: TextStyle(fontSize: w * 0.03, color: AppColors.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
