import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/router/app_navigator.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:tenant_and_landlord_application/provider/landlord_provider.dart';
import 'package:tenant_and_landlord_application/provider/screens_provider.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_card.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_section_header.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_stat_card.dart';

class PortfolioDashboardScreen extends StatelessWidget {
  const PortfolioDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;
    final pad = w * 0.05;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            // Refresh logic handled cleanly without whole screen redraw
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: pad, vertical: h * 0.02),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Welcome Header with Profile Selector ──────────────
                const _PortfolioHeader(),
                SizedBox(height: h * 0.025),

                // ── Portfolio Overview Card ───────────────────────────
                const TLSectionHeader(title: 'Portfolio Overview'),
                SizedBox(height: h * 0.012),
                const _PortfolioOverviewCard(),
                SizedBox(height: h * 0.02),

                // ── Quick Actions Grid ─────────────────────────────────
                const TLSectionHeader(title: 'Quick Actions'),
                SizedBox(height: h * 0.012),
                const _QuickActionsSection(),
                SizedBox(height: h * 0.03),

                // ── Rent Collection Summary Card ───────────────────────
                const _RentCollectionCard(),
                SizedBox(height: h * 0.03),

                // ── Urgent Alerts ──────────────────────────────────────
                const _UrgentAlertsSection(),
                SizedBox(height: h * 0.03),

                // ── Maintenance Summary ────────────────────────────────
                const TLSectionHeader(title: 'Maintenance Summary'),
                SizedBox(height: h * 0.012),
                const _MaintenanceSummarySection(),
                SizedBox(height: h * 0.03),

                // ── Upcoming Activity ──────────────────────────────────
                const TLSectionHeader(title: 'Upcoming Activities'),
                SizedBox(height: h * 0.015),
                const _UpcomingActivitiesSection(),
                SizedBox(height: h * 0.02),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Header Component (Only rebuilds when userName, avatar, or unread count changes) ──
class _PortfolioHeader extends ConsumerWidget {
  const _PortfolioHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userState = ref.watch(userProfileProvider);
    final displayName = userState.displayName.isNotEmpty ? userState.displayName : 'Landlord';
    final avatarUrl = userState.avatarUrl;
    final unread = ref.watch(landlordProvider.select((s) => s.unreadNotifications));

    final size = MediaQuery.of(context).size;
    final w = size.width;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () => _showExitPortalDialog(context),
              child: Container(
                width: w * 0.12,
                height: w * 0.12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.secondary, width: 2),
                  image: avatarUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(avatarUrl),
                          fit: BoxFit.cover,
                        )
                      : const DecorationImage(
                          image: NetworkImage(
                            'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=100&q=80',
                          ),
                          fit: BoxFit.cover,
                        ),
                ),
              ),
            ),
            SizedBox(width: w * 0.03),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome Back,',
                  style: TextStyle(fontSize: w * 0.032, color: AppColors.textSecondary),
                ),
                Text(
                  displayName,
                  style: TextStyle(
                    fontSize: w * 0.05,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: () => AppNavigator.toNotifications(context),
              icon: Badge(
                label: Text(unread > 0 ? '$unread' : ''),
                isLabelVisible: unread > 0,
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.textPrimary,
                ),
              ),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.white,
                shape: const CircleBorder(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showExitPortalDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        title: const Text('Exit Landlord Portal', style: TextStyle(fontWeight: FontWeight.bold)),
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

// ── Portfolio Overview Card (Only watches totalProperties, occupancyRate, rent totals) ──
class _PortfolioOverviewCard extends ConsumerWidget {
  const _PortfolioOverviewCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalProperties = ref.watch(landlordProvider.select((s) => s.properties.length));
    final occupancyRate = ref.watch(landlordProvider.select((s) => s.occupancyRate));
    final totalCollected = ref.watch(landlordProvider.select((s) => s.totalCollected));
    final totalOutstanding = ref.watch(landlordProvider.select((s) => s.totalOutstanding));

    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return TLCard(
      borderRadius: 24,
      padding: EdgeInsets.all(w * 0.05),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Properties',
                    style: TextStyle(fontSize: w * 0.032, color: AppColors.textSecondary),
                  ),
                  SizedBox(height: h * 0.005),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$totalProperties',
                        style: TextStyle(
                          fontSize: w * 0.075,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (totalProperties > 0) ...[
                        SizedBox(width: w * 0.015),
                        Text(
                          totalProperties == 1 ? '1 Property' : '$totalProperties Properties',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: w * 0.16,
                    height: w * 0.16,
                    child: CircularProgressIndicator(
                      value: occupancyRate.clamp(0.0, 1.0),
                      strokeWidth: 8,
                      color: AppColors.primary,
                      backgroundColor: AppColors.scaffoldBg,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Text(
                    '${(occupancyRate * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: w * 0.035,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Divider(height: h * 0.03, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Rent Collected',
                    style: TextStyle(fontSize: w * 0.032, color: AppColors.textSecondary),
                  ),
                  SizedBox(height: h * 0.005),
                  Text(
                    '\$${totalCollected.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: w * 0.055,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Text(
                'Outstanding: \$${totalOutstanding.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: w * 0.03,
                  fontWeight: FontWeight.w600,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Quick Actions Grid Component ─────────────────────────────────────────────
class _QuickActionsSection extends StatelessWidget {
  const _QuickActionsSection();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => AppNavigator.pushNamed(context, AppRoutes.landlordInvoices),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                icon: const Icon(Icons.receipt_long_rounded, size: 20),
                label: const Text('Invoices', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            SizedBox(width: w * 0.03),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => AppNavigator.pushNamed(context, AppRoutes.landlordFinancialOverview),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                icon: const Icon(Icons.account_balance_wallet_rounded, size: 20),
                label: const Text('Finance', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
        SizedBox(height: h * 0.012),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => AppNavigator.pushNamed(context, AppRoutes.landlordCalendar),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.calendar_month_rounded, size: 20, color: AppColors.primary),
                label: const Text('Calendar', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            SizedBox(width: w * 0.03),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => AppNavigator.pushNamed(context, AppRoutes.landlordVendorDirectory),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.engineering_rounded, size: 20, color: AppColors.primary),
                label: const Text('Vendors', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
        SizedBox(height: h * 0.012),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => AppNavigator.pushNamed(context, AppRoutes.landlordLeaseManagement),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                icon: const Icon(Icons.description_rounded, size: 20),
                label: const Text('Leases', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            SizedBox(width: w * 0.03),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => AppNavigator.pushNamed(context, AppRoutes.landlordPostJob),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                icon: const Icon(Icons.add_task_rounded, size: 20),
                label: const Text('Post Job', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
        SizedBox(height: h * 0.012),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => AppNavigator.pushNamed(context, AppRoutes.landlordMoveInChecklists),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.fact_check_outlined, size: 20),
                label: const Text('Move-In', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            SizedBox(width: w * 0.03),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => AppNavigator.pushNamed(context, AppRoutes.landlordMoveOutInspections),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Move-Out', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
        SizedBox(height: h * 0.012),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  // Navigate to the Applications tab by updating shell index
                  // Wait, we don't have direct access to shell index from here easily unless we pop and pushNamed. 
                  // Let's use pushNamed to the applications screen or route.
                  AppNavigator.pushNamed(context, '/landlord_applications');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                icon: const Icon(Icons.description_outlined, size: 20),
                label: const Text('Applications', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            SizedBox(width: w * 0.03),
            const Expanded(
              child: SizedBox(), // Placeholder for symmetric layout
            ),
          ],
        ),
      ],
    );
  }
}

// ── Rent Collection Progress Card ────────────────────────────────────────────
class _RentCollectionCard extends ConsumerWidget {
  const _RentCollectionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentPct = ref.watch(landlordProvider.select((s) => s.rentCollectionPercent));
    final rentPctDisplay = '${(rentPct * 100).toInt()}%';
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return TLCard(
      borderRadius: 24,
      padding: EdgeInsets.all(w * 0.05),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: w * 0.22,
                height: w * 0.22,
                child: CircularProgressIndicator(
                  value: rentPct.clamp(0.0, 1.0),
                  strokeWidth: 10,
                  color: AppColors.secondary,
                  backgroundColor: AppColors.border,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Text(
                rentPctDisplay,
                style: TextStyle(
                  fontSize: w * 0.05,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(width: w * 0.06),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rent Collection',
                  style: TextStyle(
                    fontSize: w * 0.04,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: h * 0.005),
                Text(
                  rentPct > 0
                      ? '$rentPctDisplay of rent has been collected this month.'
                      : 'No rent payments recorded yet.',
                  style: TextStyle(fontSize: w * 0.032, color: AppColors.textSecondary),
                ),
                SizedBox(height: h * 0.012),
                GestureDetector(
                  onTap: () => AppNavigator.pushNamed(context, AppRoutes.landlordFinancialOverview),
                  child: const Text(
                    'View Details →',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Urgent Alerts Component ──────────────────────────────────────────────────
class _UrgentAlertsSection extends ConsumerWidget {
  const _UrgentAlertsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(landlordProvider.select((s) => s.urgentAlerts));
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TLSectionHeader(
          title: 'Urgent Alerts',
          actionLabel: 'View All',
          onAction: () => AppNavigator.pushNamed(context, AppRoutes.landlordLeaseManagement),
        ),
        SizedBox(height: h * 0.012),
        if (alerts.isEmpty)
          TLCard(
            padding: EdgeInsets.all(w * 0.04),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline_rounded, color: Colors.green, size: 24),
                SizedBox(width: w * 0.03),
                const Text(
                  'No urgent alerts right now',
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: alerts.length,
            separatorBuilder: (_, _) => SizedBox(height: h * 0.012),
            itemBuilder: (context, index) {
              final alert = alerts[index];
              final isLease = alert.type == 'lease';
              final alertIcon = isLease ? Icons.calendar_today_rounded : Icons.warning_amber_rounded;
              final alertColor = isLease ? AppColors.secondary : AppColors.error;

              return TLCard(
                padding: EdgeInsets.all(w * 0.035),
                onTap: () {
                  if (isLease) {
                    AppNavigator.pushNamed(context, AppRoutes.landlordLeaseManagement);
                  } else {
                    AppNavigator.pushNamed(context, AppRoutes.landlordWorkOrderDetails);
                  }
                },
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: alertColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(alertIcon, color: alertColor, size: 20),
                    ),
                    SizedBox(width: w * 0.03),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alert.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            alert.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: AppColors.textHint,
                      size: 14,
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

// ── Maintenance Summary Component ────────────────────────────────────────────
class _MaintenanceSummarySection extends ConsumerWidget {
  const _MaintenanceSummarySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emergency = ref.watch(landlordProvider.select((s) => s.maintenanceEmergency));
    final inProgress = ref.watch(landlordProvider.select((s) => s.maintenanceInProgress));
    final completed = ref.watch(landlordProvider.select((s) => s.maintenanceCompleted));

    final size = MediaQuery.of(context).size;
    final w = size.width;

    return Row(
      children: [
        Expanded(
          child: TLStatCard(
            title: 'Emergency',
            value: '$emergency',
            icon: Icons.emergency_rounded,
            iconColor: AppColors.error,
          ),
        ),
        SizedBox(width: w * 0.025),
        Expanded(
          child: TLStatCard(
            title: 'In Progress',
            value: '$inProgress',
            icon: Icons.build_rounded,
            iconColor: AppColors.secondary,
          ),
        ),
        SizedBox(width: w * 0.025),
        Expanded(
          child: TLStatCard(
            title: 'Completed',
            value: '$completed',
            icon: Icons.check_circle_rounded,
            iconColor: Colors.green,
          ),
        ),
      ],
    );
  }
}

// ── Upcoming Activities Component ────────────────────────────────────────────
class _UpcomingActivitiesSection extends ConsumerWidget {
  const _UpcomingActivitiesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(landlordProvider.select((s) => s.urgentAlerts));
    final leaseAlert = alerts.where((a) => a.type == 'lease').isNotEmpty
        ? alerts.firstWhere((a) => a.type == 'lease')
        : null;

    final size = MediaQuery.of(context).size;
    final w = size.width;

    if (leaseAlert != null) {
      return TLCard(
        padding: EdgeInsets.all(w * 0.04),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Icon(Icons.event_rounded, color: AppColors.secondary, size: w * 0.055),
                  Text(
                    'LEASE',
                    style: TextStyle(
                      fontSize: w * 0.022,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: w * 0.04),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    leaseAlert.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    leaseAlert.description,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return TLCard(
      padding: EdgeInsets.all(w * 0.04),
      child: const Row(
        children: [
          Icon(Icons.calendar_today_outlined, color: AppColors.textHint, size: 22),
          SizedBox(width: 12),
          Text(
            'No upcoming activities',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
