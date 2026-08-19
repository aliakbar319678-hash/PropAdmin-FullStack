import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:intl/intl.dart';

class TenantLeaseScreen extends StatefulWidget {
  const TenantLeaseScreen({super.key});

  @override
  State<TenantLeaseScreen> createState() => _TenantLeaseScreenState();
}

class _TenantLeaseScreenState extends State<TenantLeaseScreen> {
  bool _isLoading = true;
  bool _isSigning = false;
  Map<String, dynamic>? _lease;
  List<Map<String, dynamic>> _cards = [];
  String? _selectedCardId;

  @override
  void initState() {
    super.initState();
    _fetchMyLease();
  }

  Future<void> _fetchMyLease() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient().dio.get('/leases/me').catchError((_) => null),
        ApiClient().dio.get('/payments/cards').catchError((_) => null),
      ]);

      final leaseRes = results[0];
      final cardsRes = results[1];

      Map<String, dynamic>? lease;
      if (leaseRes != null && leaseRes.data['success'] == true) {
        final d = leaseRes.data['data'];
        if (d != null) lease = Map<String, dynamic>.from(d as Map);
      }

      List<Map<String, dynamic>> cards = [];
      if (cardsRes != null && cardsRes.data['success'] == true) {
        final d = cardsRes.data['data'];
        if (d is List) cards = d.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }

      if (mounted) {
        setState(() {
          _lease = lease;
          _cards = cards;
          _selectedCardId = cards.isNotEmpty
              ? (cards.firstWhere((c) => c['is_default'] == true, orElse: () => cards.first)['id']?.toString())
              : null;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signAndPay() async {
    if (_lease == null) return;
    if (_cards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a payment card first in the Pay Rent section.')),
      );
      return;
    }

    final leaseId = _lease!['id']?.toString() ?? '';
    final depositAmount = _lease!['deposit_amount']?.toString() ?? '0';
    final rentAmount = _lease!['rent_amount']?.toString() ?? '0';
    final formattedDeposit = '\$${double.tryParse(depositAmount)?.toStringAsFixed(2) ?? depositAmount}';
    final formattedRent = '\$${double.tryParse(rentAmount)?.toStringAsFixed(2) ?? rentAmount}';

    // Show card selector + confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Sign Lease & Pay Deposits'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'By confirming, you agree to the lease terms. The following charges will be applied:',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 16),
                _buildChargeRow('Security Deposit', formattedDeposit),
                const SizedBox(height: 8),
                _buildChargeRow('First Month Rent', formattedRent),
                const Divider(height: 24),
                const Text('Pay with:', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                ..._cards.map((card) {
                  final id = card['id']?.toString() ?? '';
                  final brand = card['brand']?.toString() ?? 'Card';
                  final last4 = card['last4']?.toString() ?? '****';
                  final isSel = _selectedCardId == id;
                  return GestureDetector(
                    onTap: () => setSheetState(() => _selectedCardId = id),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSel ? AppColors.primary : AppColors.border,
                          width: isSel ? 2 : 1,
                        ),
                        color: isSel ? AppColors.primary.withValues(alpha: 0.05) : null,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.credit_card_rounded, color: isSel ? AppColors.primary : AppColors.textSecondary, size: 18),
                          const SizedBox(width: 10),
                          Expanded(child: Text('${brand[0].toUpperCase()}${brand.substring(1)} •••• $last4',
                              style: TextStyle(fontWeight: FontWeight.w600, color: isSel ? AppColors.primary : AppColors.textPrimary))),
                          if (isSel) const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 18),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm & Pay'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    if (_selectedCardId == null || _selectedCardId!.isEmpty) return;

    setState(() => _isSigning = true);
    try {
      // 1. Charge security deposit
      await ApiClient().dio.post('/payments/charge', data: {
        'leaseId': leaseId,
        'amount': double.tryParse(depositAmount) ?? 0,
        'paymentMethodId': _selectedCardId,
        'description': 'Security Deposit',
      });

      // 2. Charge first month rent
      await ApiClient().dio.post('/leases/$leaseId/pay', data: {
        'amount': double.tryParse(rentAmount) ?? 0,
        'paymentMethod': _selectedCardId,
      });

      // 3. Activate the lease
      await ApiClient().dio.patch('/leases/$leaseId/status', data: {'status': 'active'});

      await _fetchMyLease();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Lease signed and payments successful! Welcome home.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error processing payment: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSigning = false);
    }
  }

  Widget _buildChargeRow(String label, String amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        Text(amount, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(title: const Text('My Lease')),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _lease == null
                ? const Center(child: Text('No lease found. Once your landlord approves your application, your lease will appear here.', textAlign: TextAlign.center))
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPadding + 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${_lease!['property_name']} - Unit ${_lease!['unit_number']}', style: AppTextStyles.headlineMedium),
                              const SizedBox(height: 16),
                              _buildDetailRow('Start Date', DateFormat('MMM d, yyyy').format(DateTime.parse(_lease!['start_date']))),
                              _buildDetailRow('End Date', DateFormat('MMM d, yyyy').format(DateTime.parse(_lease!['end_date']))),
                              _buildDetailRow('Monthly Rent', '\$${_lease!['rent_amount']}'),
                              _buildDetailRow('Deposit Amount', '\$${_lease!['deposit_amount']}'),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Icon(
                                    _lease!['status'] == 'active' ? Icons.verified : Icons.hourglass_empty, 
                                    color: _lease!['status'] == 'active' ? Colors.green : AppColors.secondary, 
                                    size: 20
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _lease!['status'] == 'active' ? 'Lease Active' : 'Pending Signature', 
                                    style: TextStyle(
                                      color: _lease!['status'] == 'active' ? Colors.green : AppColors.secondary, 
                                      fontWeight: FontWeight.bold
                                    )
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        
                        if (_lease!['status'] == 'draft' || _lease!['status'] == 'pending') ...[
                          const SizedBox(height: 30),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            onPressed: _isSigning ? null : _signAndPay,
                              child: _isSigning
                                  ? const SizedBox(
                                      width: 24, height: 24,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                    )
                                  : const Text('Review & Sign Lease', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                        
                        const SizedBox(height: 30),
                        const Text('Documents', style: AppTextStyles.headlineMedium),
                        const SizedBox(height: 20),
                        _buildDocTile('Lease_Agreement.pdf', '2.4 MB'),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value, 
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocTile(String title, String size) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.picture_as_pdf, color: AppColors.error, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.labelMedium, overflow: TextOverflow.ellipsis),
                Text(size, style: AppTextStyles.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 16),
          const Icon(Icons.download, color: AppColors.secondary),
        ],
      ),
    );
  }
}
