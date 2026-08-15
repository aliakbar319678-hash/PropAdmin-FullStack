import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/core/router/app_navigator.dart';
import 'package:tenant_and_landlord_application/provider/landlord_provider.dart';
import 'package:tenant_and_landlord_application/provider/landlord_state.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/payment_bottom_sheet.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_card.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_status_badge.dart';
import 'package:tenant_and_landlord_application/widgets/landlord/lease_renewal_dialog.dart';
import 'package:tenant_and_landlord_application/screens/landlord/move_inspection_form_screen.dart';

final leaseDetailFutureProvider = FutureProvider.autoDispose.family<Map<String, dynamic>?, String>((ref, leaseId) async {
  try {
    final resp = await ApiClient().dio.get(ApiConstants.leaseById(leaseId));
    return resp.data['data'] as Map<String, dynamic>?;
  } catch (_) {
    return null;
  }
});

final leaseInspectionsFutureProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, leaseId) async {
  try {
    return await ref.read(landlordProvider.notifier).getLeaseInspections(leaseId);
  } catch (_) {
    return [];
  }
});

class LandlordLeaseDetailScreen extends ConsumerWidget {
  const LandlordLeaseDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arg = ModalRoute.of(context)?.settings.arguments;
    final lease = arg is Lease ? arg : null;
    final leaseId = lease?.id ?? '';

    final detailAsync = ref.watch(leaseDetailFutureProvider(leaseId));
    final inspectionsAsync = ref.watch(leaseInspectionsFutureProvider(leaseId));
    final notifier = ref.read(landlordProvider.notifier);

    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => AppNavigator.pop(context),
        ),
        title: const Text(
          'Lease Detail',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: detailAsync.when(
        data: (detail) {
          final effectiveStatus = detail?['status']?.toString() ?? lease?.status ?? 'active';

          return SingleChildScrollView(
            padding: EdgeInsets.all(w * 0.05),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Status Banner ───────────────────────────────────
                _StatusBanner(lease: lease, status: effectiveStatus),
                SizedBox(height: h * 0.025),

                // ── Lease Info Card ─────────────────────────────────
                TLCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.description_outlined, color: AppColors.primary, size: 18),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Lease Info',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.border, height: 1),
                      const SizedBox(height: 10),
                      _detailRow('Unit', detail?['unit_name']?.toString() ?? lease?.unitName ?? 'N/A'),
                      _detailRow('Property', detail?['property_name']?.toString() ?? lease?.propertyName ?? ''),
                      _detailRow('Tenant', _resolveTenantName(detail)),
                      _detailRow('Start Date', _formatDate(detail?['start_date']?.toString() ?? '') ?? (lease?.startDate ?? '')),
                      _detailRow('End Date', _formatDate(detail?['end_date']?.toString() ?? '') ?? (lease?.endDate ?? '')),
                      _detailRow('Status', effectiveStatus.toUpperCase()),
                    ],
                  ),
                ),
                SizedBox(height: h * 0.02),

                // ── Financial Card ──────────────────────────────────
                TLCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.monetization_on_outlined, color: AppColors.primary, size: 18),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Financial',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.border, height: 1),
                      const SizedBox(height: 10),
                      _detailRow(
                        'Rent / Month',
                        '\$${(double.tryParse((detail?['rent_amount'] ?? lease?.rentAmount ?? 0).toString()) ?? 0.0).toStringAsFixed(0)}',
                      ),
                      _detailRow(
                        'Security Deposit',
                        '\$${(double.tryParse((detail?['security_deposit'] ?? detail?['deposit_amount'] ?? 0).toString()) ?? 0.0).toStringAsFixed(0)}',
                      ),
                      _detailRow('Days Until Expiry', _daysLeft(lease)),
                    ],
                  ),
                ),
                SizedBox(height: h * 0.025),

                // ── Inspections Card ────────────────────────────────
                TLCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.fact_check_outlined, color: AppColors.primary, size: 18),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Inspections',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.border, height: 1),
                      const SizedBox(height: 10),
                      inspectionsAsync.when(
                        data: (inspections) {
                          if (inspections.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.all(12),
                              child: Text(
                                'No inspections found for this lease.',
                                style: TextStyle(color: AppColors.textSecondary, fontStyle: FontStyle.italic),
                              ),
                            );
                          }
                          return Column(
                            children: inspections.map((insp) {
                              return _detailRow(
                                insp['type']?.toString() ?? 'Inspection',
                                insp['status']?.toString().toUpperCase() ?? 'COMPLETED',
                              );
                            }).toList(),
                          );
                        },
                        loading: () => const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())),
                        error: (_, _) => const Text('Error loading inspections', style: TextStyle(color: AppColors.error)),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            if (leaseId.isEmpty) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MoveInspectionFormScreen(
                                  leaseId: leaseId,
                                  type: 'Mid-Lease',
                                ),
                              ),
                            ).then((refreshed) {
                              if (refreshed == true) {
                                ref.invalidate(leaseDetailFutureProvider(leaseId));
                                ref.invalidate(leaseInspectionsFutureProvider(leaseId));
                              }
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.add_task_rounded, size: 18),
                          label: const Text('New Inspection'),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: h * 0.025),

                // ── Action Buttons ──────────────────────────────────
                if (lease != null) ...[
                  _ActionButtons(
                    notifier: notifier,
                    lease: lease,
                    onRefresh: () {
                      ref.invalidate(leaseDetailFutureProvider(leaseId));
                      ref.invalidate(leaseInspectionsFutureProvider(leaseId));
                    },
                  ),
                ],
                SizedBox(height: h * 0.04),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (err, _) => Center(child: Text('Error loading lease details: $err')),
      ),
    );
  }

  static Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  static String? _formatDate(String raw) {
    if (raw.isEmpty) return null;
    final dt = DateTime.tryParse(raw);
    if (dt == null) return null;
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  static String _resolveTenantName(Map<String, dynamic>? detail) {
    final tenant = detail?['tenant'] as Map<String, dynamic>?;
    if (tenant == null) return 'N/A';
    final fn = tenant['legal_first_name']?.toString() ?? '';
    final ln = tenant['legal_last_name']?.toString() ?? '';
    final name = [fn, ln].where((s) => s.isNotEmpty).join(' ');
    return name.isNotEmpty ? name : (tenant['email']?.toString().split('@').first ?? 'N/A');
  }

  static String _daysLeft(Lease? lease) {
    if (lease == null) return 'N/A';
    if (lease.daysLeft <= 0) return 'Expired';
    return '${lease.daysLeft} days';
  }
}

class _StatusBanner extends StatelessWidget {
  final Lease? lease;
  final String status;

  const _StatusBanner({required this.lease, required this.status});

  @override
  Widget build(BuildContext context) {
    return TLCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current Status',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 4),
              TLStatusBadge(status: status, fontSize: 14),
            ],
          ),
          if (lease != null && lease!.daysLeft > 0 && lease!.daysLeft <= 60)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Expires in ${lease!.daysLeft} days',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.orange,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final LandlordNotifier notifier;
  final Lease lease;
  final VoidCallback onRefresh;

  const _ActionButtons({
    required this.notifier,
    required this.lease,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final canRenew = lease.status != 'terminated';
    final canTerminate = lease.status != 'terminated';

    return Column(
      children: [
        if (canRenew)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => _showRenewSheet(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text('Renew Lease', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        if (canRenew) const SizedBox(height: 12),
        if (canTerminate)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () => _confirmTerminate(context),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.error),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.cancel_outlined, color: AppColors.error),
              label: const Text('Terminate Lease', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.error)),
            ),
          ),
      ],
    );
  }

  void _showRenewSheet(BuildContext context) async {
    final data = await LeaseRenewalDialog.show(
      context,
      tenantName: lease.tenantName,
      currentRent: lease.rentAmount,
    );
    if (data != null && context.mounted) {
      PaymentBottomSheet.show(
        context: context,
        amount: 25.0,
        title: 'Lease Renewal Fee',
        subtitle: 'A \$25.00 fee is required to renew this lease.',
        type: 'renewal',
        onSuccess: () async {
          try {
            final start = data.startDate;
            final end = DateTime(start.year, start.month + data.durationMonths, start.day);
            await notifier.renewLease(lease.id, {
              'rentAmount': data.proposedRent,
              'startDate': start.toIso8601String(),
              'endDate': end.toIso8601String(),
              'notes': data.notes,
            });
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Lease renewed successfully ✅'), backgroundColor: Color(0xFF27AE60)),
              );
              onRefresh();
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
              );
            }
          }
        },
      );
    }
  }

  void _confirmTerminate(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Terminate Lease', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to terminate this lease? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final messenger = ScaffoldMessenger.of(context);
              try {
                await notifier.updateLeaseStatus(lease.id, 'terminated');
                messenger.showSnackBar(
                  const SnackBar(content: Text('Lease terminated.'), backgroundColor: AppColors.error),
                );
                onRefresh();
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Terminate', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
