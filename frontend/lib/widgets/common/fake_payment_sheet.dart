import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';

class FakePaymentSheet extends StatefulWidget {
  final String title;
  final double amount;
  final String paymentType;
  final String description;
  final Map<String, dynamic>? metadata;
  final Function(String transactionId)? onSuccess;

  const FakePaymentSheet({
    super.key,
    required this.title,
    required this.amount,
    required this.paymentType,
    required this.description,
    this.metadata,
    this.onSuccess,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required double amount,
    required String paymentType,
    required String description,
    Map<String, dynamic>? metadata,
    Function(String transactionId)? onSuccess,
  }) async {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FakePaymentSheet(
        title: title,
        amount: amount,
        paymentType: paymentType,
        description: description,
        metadata: metadata,
        onSuccess: onSuccess,
      ),
    );
  }

  @override
  State<FakePaymentSheet> createState() => _FakePaymentSheetState();
}

class _FakePaymentSheetState extends State<FakePaymentSheet> {
  bool _isLoadingCard = true;
  bool _isProcessing = false;
  bool _isSuccess = false;
  bool _showCardForm = false;
  String? _error;

  Map<String, dynamic>? _savedCard;
  String _fakeTxnId = '';

  // Card form controllers
  final _nameCtrl = TextEditingController();
  final _numberCtrl = TextEditingController();
  final _expiryCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchSavedCard();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _numberCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchSavedCard() async {
    try {
      final res = await ApiClient().dio.get('/payments/saved-card');
      if (res.data['success'] == true && res.data['hasCard'] == true) {
        setState(() {
          _savedCard = res.data['card'];
          _showCardForm = false;
          _isLoadingCard = false;
        });
      } else {
        setState(() {
          _savedCard = null;
          _showCardForm = true;
          _isLoadingCard = false;
        });
      }
    } catch (_) {
      setState(() {
        _showCardForm = true;
        _isLoadingCard = false;
      });
    }
  }

  Future<void> _processPayment() async {
    setState(() {
      _isProcessing = true;
      _error = null;
    });

    try {
      String cardLast4 = '4242';

      if (_showCardForm) {
        // Form validation
        final name = _nameCtrl.text.trim();
        if (name.isEmpty) {
          throw Exception('Please enter cardholder name');
        }

        final rawNumber = _numberCtrl.text.replaceAll(' ', '').trim();
        if (rawNumber.length < 15 || rawNumber.length > 16) {
          throw Exception('Please enter a valid 16-digit card number');
        }

        final exp = _expiryCtrl.text.trim();
        if (exp.length != 5 || !exp.contains('/')) {
          throw Exception('Please enter expiry in MM/YY format (e.g. 12/28)');
        }

        final parts = exp.split('/');
        final m = int.tryParse(parts[0]) ?? 0;
        final y = int.tryParse('20${parts[1]}') ?? 0;
        if (m < 1 || m > 12) {
          throw Exception('Invalid expiry month (must be 01 to 12)');
        }

        final now = DateTime.now();
        if (y < now.year || (y == now.year && m < now.month)) {
          throw Exception('Card has expired. Please enter a valid future date.');
        }

        final cvv = _cvvCtrl.text.trim();
        if (cvv.length < 3 || cvv.length > 4) {
          throw Exception('Please enter a valid 3 or 4-digit CVV');
        }

        // Save card to DB
        final saveRes = await ApiClient().dio.post('/payments/saved-card', data: {
          'cardholderName': name,
          'cardNumber': rawNumber,
          'cardExpiry': exp,
        });

        if (saveRes.data['success'] == true) {
          _savedCard = saveRes.data['card'];
          cardLast4 = _savedCard?['card_last4'] ?? rawNumber.substring(rawNumber.length - 4);
        }
      } else if (_savedCard != null) {
        cardLast4 = _savedCard!['card_last4'] ?? '4242';
      }

      // Simulate network processing delay for realistic UX (1.5s)
      await Future.delayed(const Duration(milliseconds: 1500));

      // Process payment in DB
      final payRes = await ApiClient().dio.post('/payments/process', data: {
        'paymentType': widget.paymentType,
        'amount': widget.amount,
        'description': widget.description,
        'cardLast4': cardLast4,
        'metadata': widget.metadata ?? {},
      });

      if (payRes.data['success'] == true) {
        final txnId = payRes.data['transactionId'] ?? 'TXN-${DateTime.now().millisecondsSinceEpoch}';
        setState(() {
          _fakeTxnId = txnId;
          _isProcessing = false;
          _isSuccess = true;
        });

        if (widget.onSuccess != null) {
          widget.onSuccess!(txnId);
        }
      } else {
        throw Exception(payRes.data['message'] ?? 'Payment failed');
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _error = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    return Container(
      padding: EdgeInsets.only(
        bottom: media.viewInsets.bottom + 20,
        left: 20,
        right: 20,
        top: 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (_isSuccess) ...[
              _buildSuccessView(),
            ] else ...[
              // Title & Amount Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '\$${widget.amount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                widget.description,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const Divider(height: 32),

              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Text(_error!, style: TextStyle(color: Colors.red.shade800, fontSize: 13)),
                ),
                const SizedBox(height: 16),
              ],

              if (_isLoadingCard)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_savedCard != null) ...[
                _buildSavedCardOptionsView(),
                if (_showCardForm) ...[
                  const SizedBox(height: 16),
                  _buildCardFormView(),
                ],
              ] else ...[
                _buildCardFormView(),
              ],

              const SizedBox(height: 24),

              // Pay Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _processPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isProcessing
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            ),
                            SizedBox(width: 12),
                            Text('Processing Payment...', style: TextStyle(color: Colors.white, fontSize: 16)),
                          ],
                        )
                      : Text(
                          'Pay \$${widget.amount.toStringAsFixed(2)} Now',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSavedCardOptionsView() {
    final last4 = _savedCard?['card_last4'] ?? '4242';
    final cardType = _savedCard?['card_type'] ?? 'Visa';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('PAYMENT METHOD', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 12),
        // Option 1: Saved Card
        GestureDetector(
          onTap: () => setState(() => _showCardForm = false),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: !_showCardForm ? Colors.blue.shade50.withOpacity(0.5) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: !_showCardForm ? AppColors.primary : Colors.grey.shade300),
            ),
            child: Row(
              children: [
                Icon(!_showCardForm ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: AppColors.primary),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
                  child: Text(cardType.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Text('•••• $last4', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Option 2: Add New Card
        GestureDetector(
          onTap: () => setState(() => _showCardForm = true),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _showCardForm ? Colors.blue.shade50.withOpacity(0.5) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _showCardForm ? AppColors.primary : Colors.grey.shade300),
            ),
            child: Row(
              children: [
                Icon(_showCardForm ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: AppColors.primary),
                const SizedBox(width: 12),
                const Icon(Icons.add_card, color: Colors.grey),
                const SizedBox(width: 12),
                const Text('Add New Card', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCardFormView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('ENTER CARD DETAILS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
            if (_savedCard != null)
              TextButton(
                onPressed: () {
                  setState(() {
                    _showCardForm = false;
                  });
                },
                child: const Text('Use Saved Card', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
            LengthLimitingTextInputFormatter(40),
          ],
          decoration: InputDecoration(
            labelText: 'Cardholder Name',
            hintText: 'e.g. John Doe',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _numberCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(16),
            CardNumberFormatter(),
          ],
          decoration: InputDecoration(
            labelText: 'Card Number',
            hintText: '4242 4242 4242 4242',
            prefixIcon: const Icon(Icons.credit_card_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _expiryCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                  CardExpiryFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: 'Expiry (MM/YY)',
                  hintText: '12/28',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _cvvCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: InputDecoration(
                  labelText: 'CVV',
                  hintText: '123',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSuccessView() {
    return Column(
      children: [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 48),
        ),
        const SizedBox(height: 16),
        const Text(
          'Payment Successful!',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          'Transaction ID: $_fakeTxnId',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _receiptRow('Amount Paid', '\$${widget.amount.toStringAsFixed(2)}'),
              const Divider(height: 16),
              _receiptRow('Payment For', widget.title),
              const Divider(height: 16),
              _receiptRow('Status', 'COMPLETED', isGreen: true),
            ],
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Done', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _receiptRow(String label, String value, {bool isGreen = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: isGreen ? Colors.green.shade700 : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// Automatically inserts a space every 4 digits (e.g. 4242 4242 4242 4242)
class CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(' ', '');
    if (text.isEmpty) return newValue;

    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      final nonZeroIndex = i + 1;
      if (nonZeroIndex % 4 == 0 && nonZeroIndex != text.length) {
        buffer.write(' ');
      }
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Automatically inserts '/' after 2 digits (e.g. 12/28)
class CardExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll('/', '');
    if (text.isEmpty) return newValue;

    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      if (i == 2) buffer.write('/');
      buffer.write(text[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
