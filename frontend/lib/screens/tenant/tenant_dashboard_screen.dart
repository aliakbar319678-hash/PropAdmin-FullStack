import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_user_avatar.dart';

class TenantDashboardScreen extends StatefulWidget {
  const TenantDashboardScreen({super.key});
  @override
  State<TenantDashboardScreen> createState() => _TenantDashboardScreenState();
}

class _TenantDashboardScreenState extends State<TenantDashboardScreen> {
  String _userName = '';
  Map<String, dynamic>? _lease;
  bool _leaseLoading = true;

  @override
  void initState() { super.initState(); _loadData(); }

  Future<void> _loadData() async {
    try {
      final resp = await ApiClient().dio.get(ApiConstants.userProfile);
      final data = resp.data['data'] as Map<String, dynamic>? ?? {};
      final name = data['legal_first_name']?.toString() ?? data['display_name']?.toString() ?? data['email']?.toString().split('@').first ?? 'Tenant';
      if (mounted) setState(() => _userName = name);
    } catch (_) {}
    try {
      final resp = await ApiClient().dio.get(ApiConstants.tenantActiveLease);
      final data = resp.data['data'];
      if (mounted) setState(() { _lease = data != null ? Map<String, dynamic>.from(data as Map) : null; _leaseLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _leaseLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final displayName = _userName.isEmpty ? 'Tenant' : _userName;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('My Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_none), onPressed: () => Navigator.pushNamed(context, '/notifications')),
          const Padding(padding: EdgeInsets.only(right: 16), child: TLUserAvatar(radius: 18)),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPadding + 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Welcome back, $displayName!', style: AppTextStyles.headlineMedium),
              const SizedBox(height: 20),
              _buildLeaseCard(),
              const SizedBox(height: 30),
              const Text('Quick Actions', style: AppTextStyles.headlineMedium),
              const SizedBox(height: 20),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2, crossAxisSpacing: 16, mainAxisSpacing: 16, childAspectRatio: 1.2,
                children: [
                  _buildActionCard(context, Icons.payment, 'Pay Rent', '/tenant_pay_rent'),
                  _buildActionCard(context, Icons.build, 'Report Issue', '/tenant_create_ticket'),
                  _buildActionCard(context, Icons.description, 'My Lease', '/tenant_lease'),
                  _buildActionCard(context, Icons.search_rounded, 'Browse Properties', '/tenant_browse_properties'),
                ],
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildLeaseCard() {
    if (_leaseLoading) {
      return Container(height: 130, decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(16)), child: const Center(child: CircularProgressIndicator(color: Colors.white)));
    }
    if (_lease == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 4))]),
        child: Row(children: [
          const Icon(Icons.home_work_outlined, color: AppColors.textSecondary, size: 36),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('No Active Lease', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            const Text('Browse properties to find your next home.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 10),
            GestureDetector(onTap: () => Navigator.pushNamed(context, '/tenant_browse_properties'), child: const Text('Browse now →', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13))),
          ])),
        ]),
      );
    }
    final propertyName = _lease!['property_name']?.toString() ?? _lease!['property']?['name']?.toString() ?? 'Your Property';
    final unitNum = _lease!['unit_number']?.toString() ?? '';
    final rentDue = _lease!['next_due_date']?.toString();
    final rentAmt = _lease!['monthly_rent']?.toString() ?? _lease!['rent_amount']?.toString() ?? '0';
    final formattedRent = '\$${double.tryParse(rentAmt)?.toStringAsFixed(2) ?? rentAmt}';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.15), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(unitNum.isNotEmpty ? ' - Unit ' : propertyName, style: const TextStyle(color: AppColors.white, fontWeight: FontWeight.bold, fontSize: 16), overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(8)), child: const Text('Active', style: TextStyle(color: AppColors.white, fontSize: 12, fontWeight: FontWeight.w600))),
        ]),
        const SizedBox(height: 20),
        if (rentDue != null) Text('Next Rent Due: ', style: const TextStyle(color: AppColors.white, fontSize: 14)),
        const SizedBox(height: 8),
        Text(formattedRent, style: const TextStyle(color: AppColors.white, fontSize: 28, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _buildActionCard(BuildContext context, IconData icon, String title, String route) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, route),
      child: Container(
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))]),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: AppColors.primary, size: 32),
          const SizedBox(height: 12),
          Text(title, style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w600), textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, maxLines: 2),
        ]),
      ),
    );
  }
}
