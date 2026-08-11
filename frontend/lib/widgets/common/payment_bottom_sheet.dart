import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../core/api_client.dart';
import '../../core/api_constants.dart';
import 'dart:convert';

class PaymentBottomSheet extends StatefulWidget {
  final double amount;
  final String title;
  final String subtitle;
  final VoidCallback onSuccess;
  final VoidCallback? onCancel;
  final String? type; // 'rent', 'setup', 'listing', 'renewal'
  final String? propertyId;
  final String? leaseId;
  final String? unitId;

  const PaymentBottomSheet({
    super.key,
    required this.amount,
    required this.title,
    required this.subtitle,
    required this.onSuccess,
    this.onCancel,
    this.type,
    this.propertyId,
    this.leaseId,
    this.unitId,
  });

  static Future<void> show({
    required BuildContext context,
    required double amount,
    required String title,
    required String subtitle,
    required VoidCallback onSuccess,
    VoidCallback? onCancel,
    String? type,
    String? propertyId,
    String? leaseId,
    String? unitId,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => PaymentBottomSheet(
        amount: amount,
        title: title,
        subtitle: subtitle,
        onSuccess: onSuccess,
        onCancel: onCancel,
        type: type,
        propertyId: propertyId,
        leaseId: leaseId,
        unitId: unitId,
      ),
    );
  }

  @override
  State<PaymentBottomSheet> createState() => _PaymentBottomSheetState();
}

class _PaymentBottomSheetState extends State<PaymentBottomSheet> {
  bool _isLoading = true;
  bool _isProcessing = false;
  String? _error;
  List<dynamic> _cards = [];
  String? _selectedCardId;
  bool _showAddCard = false;

  // Add Card Form
  final _formKey = GlobalKey<FormState>();
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController(); // MM/YY
  final _cvcController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchCards();
  }

  Future<void> _fetchCards() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await ApiClient().dio.get(ApiConstants.paymentCards);
      final data = response.data;
      if (data['status'] == 'success') {
        setState(() {
          _cards = data['cards'];
          if (_cards.isNotEmpty) {
            final defaultCard = _cards.firstWhere((c) => c['is_default'] == true, orElse: () => _cards.first);
            _selectedCardId = defaultCard['id'];
          } else {
            _showAddCard = true;
          }
        });
      }
    } catch (e) {
      setState(() => _error = "Failed to load payment methods.");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteCard(String id) async {
    try {
      setState(() => _isLoading = true);
      await ApiClient().dio.delete(ApiConstants.paymentCardDelete(id));
      await _fetchCards();
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = "Failed to delete card.";
      });
    }
  }

  Future<void> _processPayment() async {
    setState(() {
      _isProcessing = true;
      _error = null;
    });

    String? paymentMethodIdToCharge = _selectedCardId;

    try {
      // 1. If adding a new card, create setup intent and attach it to Stripe
      if (_showAddCard) {
        if (!_formKey.currentState!.validate()) {
          setState(() => _isProcessing = false);
          return;
        }

        // Call backend to create setup intent
        final setupRes = await ApiClient().dio.post(ApiConstants.paymentSetupIntent);
        final clientSecret = setupRes.data['client_secret'];
        final intentId = clientSecret.split('_secret_')[0];

        // Parse expiry
        final parts = _expiryController.text.split('/');
        final expMonth = parts[0];
        final expYear = parts.length > 1 ? '20${parts[1]}' : '';

        // Call Stripe REST API to confirm setup intent
        final stripeRes = await Dio().post(
          'https://api.stripe.com/v1/setup_intents/$intentId/confirm',
          options: Options(
            headers: {
              'Authorization': 'Bearer ${ApiConstants.stripePublishableKey}',
            },
            contentType: Headers.formUrlEncodedContentType,
            validateStatus: (status) => true,
          ),
          data: {
            'payment_method_data[type]': 'card',
            'payment_method_data[card][number]': _cardNumberController.text.replaceAll(' ', ''),
            'payment_method_data[card][exp_month]': expMonth,
            'payment_method_data[card][exp_year]': expYear,
            'payment_method_data[card][cvc]': _cvcController.text,
            'client_secret': clientSecret,
          },
        );

        final stripeData = stripeRes.data is String ? jsonDecode(stripeRes.data) : stripeRes.data;
        if (stripeRes.statusCode != 200) {
          throw Exception(stripeData['error']?['message'] ?? 'Failed to add card');
        }

        paymentMethodIdToCharge = stripeData['payment_method'];
      }

      // 2. Charge using the selected or newly added card
      final chargeRes = await ApiClient().dio.post(
        ApiConstants.paymentCharge,
        data: {
          'amount': widget.amount,
          'payment_method_id': paymentMethodIdToCharge,
          'type': widget.type ?? 'fee',
          'property_id': widget.propertyId,
          'lease_id': widget.leaseId,
          'unit_id': widget.unitId,
        },
      );

      if (chargeRes.data['status'] == 'success') {
        // Show success animation or just return
        if (mounted) {
          Navigator.pop(context);
          widget.onSuccess();
        }
      } else {
        throw Exception(chargeRes.data['message'] ?? 'Payment failed');
      }

    } catch (e) {
      setState(() {
        _error = e is Exception ? e.toString().replaceAll('Exception: ', '') : 'An unexpected error occurred';
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_outline, color: Colors.green),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  Navigator.pop(context);
                  if (widget.onCancel != null) widget.onCancel!();
                },
              )
            ],
          ),
          Text(
            widget.subtitle,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
          const SizedBox(height: 16),

          if (_error != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                _error!,
                style: TextStyle(color: Colors.red.shade700),
              ),
            ),

          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(),
              ),
            )
          else ...[
            if (_cards.isNotEmpty && !_showAddCard) ...[
              const Text("Saved Cards", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ..._cards.map((card) => _buildCardTile(card)),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => setState(() => _showAddCard = true),
                icon: const Icon(Icons.add),
                label: const Text("Add New Card"),
              ),
            ],

            if (_showAddCard) _buildAddCardForm(),

            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isProcessing ? null : _processPayment,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue.shade700,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isProcessing
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(
                      'Pay \$${widget.amount.toStringAsFixed(2)} Now',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
            ),
            const SizedBox(height: 24),
          ]
        ],
      ),
    );
  }

  Widget _buildCardTile(dynamic card) {
    final isSelected = _selectedCardId == card['id'];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border.all(color: isSelected ? Colors.blue : Colors.grey.shade300, width: isSelected ? 2 : 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(
          Icons.credit_card,
          color: isSelected ? Colors.blue : Colors.grey,
        ),
        title: Text('•••• ${card['last4']}'),
        subtitle: Text('Expires ${card['exp_month']}/${card['exp_year']}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (card['is_default'])
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('Default', style: TextStyle(color: Colors.green.shade700, fontSize: 12)),
              ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _deleteCard(card['id']),
            ),
          ],
        ),
        onTap: () {
          setState(() {
            _selectedCardId = card['id'];
          });
        },
      ),
    );
  }

  Widget _buildAddCardForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text("Add New Card", style: TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              if (_cards.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _showAddCard = false),
                  child: const Text("Cancel"),
                )
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _cardNumberController,
            decoration: InputDecoration(
              labelText: 'Card Number',
              hintText: '0000 0000 0000 0000',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              prefixIcon: const Icon(Icons.credit_card),
            ),
            keyboardType: TextInputType.number,
            validator: (value) => (value == null || value.length < 15) ? 'Invalid card number' : null,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _expiryController,
                  decoration: InputDecoration(
                    labelText: 'Expiry',
                    hintText: 'MM/YY',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  keyboardType: TextInputType.datetime,
                  validator: (value) {
                    if (value == null || !value.contains('/')) return 'MM/YY required';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: TextFormField(
                  controller: _cvcController,
                  decoration: InputDecoration(
                    labelText: 'CVC',
                    hintText: '123',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  validator: (value) => (value == null || value.length < 3) ? 'Required' : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvcController.dispose();
    super.dispose();
  }
}
