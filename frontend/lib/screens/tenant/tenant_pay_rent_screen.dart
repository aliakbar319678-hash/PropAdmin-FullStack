import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:intl/intl.dart';

class TenantPayRentScreen extends StatefulWidget {
  const TenantPayRentScreen({super.key});

  @override
  State<TenantPayRentScreen> createState() => _TenantPayRentScreenState();
}

class _TenantPayRentScreenState extends State<TenantPayRentScreen> {
  bool _isLoading = true;
  bool _isPaying = false;
  Map<String, dynamic>? _lease;
  List<Map<String, dynamic>> _paymentHistory = [];
  List<Map<String, dynamic>> _cards = [];
  String? _selectedCardId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      // Load active lease, payment history, and saved cards in parallel
      final results = await Future.wait([
        ApiClient().dio.get(ApiConstants.tenantActiveLease).catchError((_) => null),
        ApiClient().dio.get(ApiConstants.paymentHistory).catchError((_) => null),
        ApiClient().dio.get(ApiConstants.paymentCards).catchError((_) => null),
      ]);

      final leaseRes = results[0];
      final historyRes = results[1];
      final cardsRes = results[2];

      Map<String, dynamic>? lease;
      if (leaseRes != null && leaseRes.data['success'] == true) {
        final d = leaseRes.data['data'];
        if (d != null) lease = Map<String, dynamic>.from(d as Map);
      }

      List<Map<String, dynamic>> history = [];
      if (historyRes != null && historyRes.data['success'] == true) {
        final d = historyRes.data['data'];
        if (d is List) {
          history = d.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }

      List<Map<String, dynamic>> cards = [];
      if (cardsRes != null && cardsRes.data['success'] == true) {
        final d = cardsRes.data['data'];
        if (d is List) {
          cards = d.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }

      if (mounted) {
        setState(() {
          _lease = lease;
          _paymentHistory = history;
          _cards = cards;
          _selectedCardId = cards.isNotEmpty
              ? (cards.firstWhere(
                  (c) => c['is_default'] == true,
                  orElse: () => cards.first,
                )['id']?.toString())
              : null;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() { _error = 'Failed to load data. Pull to refresh.'; _isLoading = false; });
      }
    }
  }

  Future<void> _payNow() async {
    if (_lease == null) return;
    if (_selectedCardId == null || _selectedCardId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a payment card first.')),
      );
      return;
    }

    final leaseId = _lease!['id']?.toString() ?? '';
    final amount = _lease!['rent_amount']?.toString() ?? _lease!['monthly_rent']?.toString() ?? '0';

    setState(() => _isPaying = true);
    try {
      final res = await ApiClient().dio.post(
        '/leases/$leaseId/pay',
        data: {
          'amount': double.tryParse(amount) ?? 0,
          'paymentMethod': _selectedCardId,
        },
      );
      if (!mounted) return;
      if (res.data['success'] == true) {
        _showSuccessDialog(amount);
        _loadData(); // Refresh history
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.data['message']?.toString() ?? 'Payment failed.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Pay Rent'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : SafeArea(
                  child: RefreshIndicator(
                    onRefresh: _loadData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPadding + 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildBalanceCard(w),
                          const SizedBox(height: 24),
                          const Text('Payment Method', style: AppTextStyles.headlineMedium),
                          const SizedBox(height: 16),
                          _buildCardSelector(w),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isPaying || _lease == null ? null : _payNow,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                minimumSize: const Size(double.infinity, 56),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
                              ),
                              child: _isPaying
                                  ? const SizedBox(
                                      width: 24, height: 24,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                    )
                                  : const Text('Pay Now', style: AppTextStyles.buttonText),
                            ),
                          ),
                          const SizedBox(height: 32),
                          const Text('Payment History', style: AppTextStyles.headlineMedium),
                          const SizedBox(height: 16),
                          _buildHistoryList(w),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }

  Widget _buildBalanceCard(double w) {
    if (_lease == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: const Center(
          child: Text(
            'No active lease found.\nContact your landlord to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final rentAmount = double.tryParse(
      (_lease!['rent_amount'] ?? _lease!['monthly_rent'] ?? '0').toString(),
    ) ?? 0;
    final formattedRent = NumberFormat.currency(symbol: '\$').format(rentAmount);
    final propertyName = _lease!['property_name']?.toString() ?? 'Your Property';
    final unitNumber = _lease!['unit_number']?.toString() ?? '';
    final nextDue = _lease!['next_due_date']?.toString() ?? _lease!['due_date']?.toString();

    String formattedDue = '';
    if (nextDue != null && nextDue.isNotEmpty) {
      try {
        formattedDue = DateFormat('MMMM d, yyyy').format(DateTime.parse(nextDue));
      } catch (_) {
        formattedDue = nextDue;
      }
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.2), blurRadius: 12, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.home_rounded, color: Colors.white70, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  unitNumber.isNotEmpty ? '$propertyName — Unit $unitNumber' : propertyName,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Monthly Rent Due', style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 6),
          Text(formattedRent, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
          if (formattedDue.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.calendar_today_rounded, color: Colors.white70, size: 14),
                const SizedBox(width: 6),
                Text('Due: $formattedDue', style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardSelector(double w) {
    if (_cards.isEmpty) {
      return GestureDetector(
        onTap: () => Navigator.pushNamed(context, '/payment_cards'),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary, width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: const Row(
            children: [
              Icon(Icons.add_card_rounded, color: AppColors.primary),
              SizedBox(width: 16),
              Expanded(
                child: Text(
                  'Add a Payment Card',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textHint),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _cards.map((card) {
        final id = card['id']?.toString() ?? '';
        final brand = card['brand']?.toString() ?? 'Card';
        final last4 = card['last4']?.toString() ?? '****';
        final isSelected = _selectedCardId == id;

        return GestureDetector(
          onTap: () => setState(() => _selectedCardId = id),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary.withValues(alpha: 0.05) : AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2))],
            ),
            child: Row(
              children: [
                Icon(Icons.credit_card_rounded, color: isSelected ? AppColors.primary : AppColors.textSecondary),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${brand[0].toUpperCase()}${brand.substring(1)} •••• $last4',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isSelected ? AppColors.primary : AppColors.textPrimary,
                        ),
                      ),
                      if (card['is_default'] == true)
                        const Text('Default', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.check_circle_rounded, color: AppColors.primary),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHistoryList(double w) {
    if (_paymentHistory.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Text('No payment history yet.', style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _paymentHistory.length,
      itemBuilder: (context, index) {
        final payment = _paymentHistory[index];
        final amount = double.tryParse(payment['amount']?.toString() ?? '0') ?? 0;
        final formattedAmount = NumberFormat.currency(symbol: '\$').format(amount);
        final createdAt = payment['created_at']?.toString() ?? payment['paid_at']?.toString() ?? '';
        String formattedDate = '';
        if (createdAt.isNotEmpty) {
          try {
            formattedDate = DateFormat('MMM d, yyyy').format(DateTime.parse(createdAt).toLocal());
          } catch (_) {
            formattedDate = createdAt;
          }
        }
        final status = payment['status']?.toString() ?? 'completed';
        final isPaid = status == 'completed' || status == 'succeeded';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isPaid ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPaid ? Icons.check_rounded : Icons.hourglass_empty_rounded,
                color: isPaid ? Colors.green : Colors.orange,
              ),
            ),
            title: Text(
              'Rent Payment — $formattedAmount',
              style: AppTextStyles.labelMedium,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(formattedDate, style: AppTextStyles.bodySmall),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isPaid ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isPaid ? 'Paid' : status,
                style: TextStyle(
                  color: isPaid ? Colors.green : Colors.orange,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 64, color: AppColors.textHint),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccessDialog(String amount) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_outline, color: Colors.green, size: 48),
            ),
            const SizedBox(height: 20),
            const Text('Payment Successful!', style: AppTextStyles.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Your rent payment of \$${double.tryParse(amount)?.toStringAsFixed(2) ?? amount} has been processed successfully.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Done', style: AppTextStyles.buttonText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
