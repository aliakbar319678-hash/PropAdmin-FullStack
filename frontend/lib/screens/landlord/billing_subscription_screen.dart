import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/api_constants.dart';
import '../../widgets/common/payment_bottom_sheet.dart';
import 'package:intl/intl.dart';

class BillingSubscriptionScreen extends StatefulWidget {
  const BillingSubscriptionScreen({super.key});

  @override
  State<BillingSubscriptionScreen> createState() => _BillingSubscriptionScreenState();
}

class _BillingSubscriptionScreenState extends State<BillingSubscriptionScreen> {
  bool _isLoading = true;
  int _activeUnits = 0;
  List<dynamic> _history = [];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      // 1. Fetch properties to count active units
      final propRes = await ApiClient().dio.get(ApiConstants.properties);
      if (propRes.data['success'] == true) {
        final props = propRes.data['data'] as List<dynamic>;
        _activeUnits = props.length; // Assume each property listed counts as a unit for simplicity
      }

      // 2. Fetch payment history
      final histRes = await ApiClient().dio.get(ApiConstants.paymentHistory);
      if (histRes.data['success'] == true) {
        _history = histRes.data['data'];
      }
    } catch (e) {
      debugPrint('Error fetching billing data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _managePaymentMethods() {
    PaymentBottomSheet.show(
      context: context,
      amount: 0.0, // Using sheet just to manage cards
      title: 'Manage Payment Methods',
      subtitle: 'Add or remove saved cards',
      type: 'manage',
      onSuccess: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final double monthlyCost = _activeUnits * 9.99;
    final bool hasFailedPayment = _history.any((t) => t['status'] == 'failed');

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Billing & Subscription'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasFailedPayment)
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800),
                              const SizedBox(width: 8),
                              Text(
                                'Payment Failed',
                                style: TextStyle(
                                  color: Colors.orange.shade900,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Your last payment failed. Please update your payment method to avoid service interruption.',
                            style: TextStyle(color: Colors.orange.shade900),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _managePaymentMethods,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange.shade600,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Update Payment Method'),
                          ),
                        ],
                      ),
                    ),

                  // Subscription Summary Card
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Current Subscription',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Active Units:', style: TextStyle(color: Colors.grey)),
                              Text('$_activeUnits', style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Rate per Unit:', style: TextStyle(color: Colors.grey)),
                              const Text('\$9.99 / month', style: TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                          const Divider(height: 32),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Monthly Cost',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                '\$${monthlyCost.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Payment History',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      TextButton(
                        onPressed: _managePaymentMethods,
                        child: const Text('Manage Cards'),
                      )
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (_history.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      alignment: Alignment.center,
                      child: const Text('No payment history found', style: TextStyle(color: Colors.grey)),
                    )
                  else
                    ..._history.map((tx) {
                      final date = DateTime.tryParse(tx['created_at'] ?? '');
                      final dateStr = date != null ? DateFormat('MMM dd, yyyy').format(date) : 'Unknown';
                      final amount = double.tryParse(tx['amount']?.toString() ?? '0') ?? 0;
                      final isSuccess = tx['status'] != 'failed';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isSuccess ? Colors.green.shade50 : Colors.red.shade50,
                            child: Icon(
                              isSuccess ? Icons.check : Icons.close,
                              color: isSuccess ? Colors.green : Colors.red,
                            ),
                          ),
                          title: Text(tx['type']?.toString().toUpperCase() ?? 'PAYMENT'),
                          subtitle: Text(dateStr),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '\$${amount.toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              Text(
                                isSuccess ? 'Paid' : 'Failed',
                                style: TextStyle(
                                  color: isSuccess ? Colors.green : Colors.red,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
