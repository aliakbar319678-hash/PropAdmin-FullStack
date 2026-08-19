import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../theme/apptheme.dart';
import '../../widgets/common/fake_payment_sheet.dart';

class LandlordPaymentScreen extends StatefulWidget {
  const LandlordPaymentScreen({super.key});

  @override
  State<LandlordPaymentScreen> createState() => _LandlordPaymentScreenState();
}

class _LandlordPaymentScreenState extends State<LandlordPaymentScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _savedCard;
  bool _hasPaidSetupFee = false;

  static const double _setupFee = 49.99;

  @override
  void initState() {
    super.initState();
    _loadPaymentState();
  }

  Future<void> _loadPaymentState() async {
    setState(() => _isLoading = true);
    try {
      final cardRes = await ApiClient().dio.get('/payments/saved-card');
      if (cardRes.data['success'] == true && cardRes.data['hasCard'] == true) {
        _savedCard = cardRes.data['card'];
      }

      final checkRes = await ApiClient().dio.get('/payments/check/setup_fee');
      _hasPaidSetupFee = checkRes.data['hasPaid'] == true;
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  void _triggerSetupPayment() {
    FakePaymentSheet.show(
      context,
      title: 'Landlord One-Time Setup Fee',
      amount: _setupFee,
      paymentType: 'setup_fee',
      description: 'One-time registration and platform setup fee',
      onSuccess: (txnId) {
        _loadPaymentState();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Landlord Billing & Setup'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: _hasPaidSetupFee
                          ? const LinearGradient(colors: [Colors.green, Colors.teal])
                          : AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _hasPaidSetupFee ? 'ACCOUNT ACTIVE' : 'SETUP REQUIRED',
                          style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _hasPaidSetupFee ? 'One-Time Setup Fee Paid' : 'Landlord Platform Setup Fee',
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _hasPaidSetupFee
                              ? 'You have full access to list properties and manage leases.'
                              : 'Pay a one-time \$49.99 setup fee to activate your account.',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Saved Payment Method Card
                  const Text(
                    'Saved Payment Method',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),

                  if (_savedCard != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              (_savedCard!['card_type'] ?? 'VISA').toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '•••• •••• •••• ${_savedCard!['card_last4'] ?? "4242"}',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${_savedCard!['cardholder_name'] ?? "Saved Card"} • Exp ${_savedCard!['card_expiry'] ?? "12/28"}',
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              FakePaymentSheet.show(
                                context,
                                title: 'Update Saved Card',
                                amount: 0.01,
                                paymentType: 'card_update',
                                description: 'Verify and save new payment card',
                                onSuccess: (_) => _loadPaymentState(),
                              );
                            },
                            child: const Text('Change'),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Center(
                        child: Text(
                          'No saved card found. Your card will be saved automatically upon your first payment.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  if (!_hasPaidSetupFee) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _triggerSetupPayment,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text(
                          'Pay \$49.99 Setup Fee Now',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
