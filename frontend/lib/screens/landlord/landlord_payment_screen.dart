import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import '../../core/api_client.dart';
import '../../core/api_constants.dart';

class LandlordPaymentScreen extends StatefulWidget {
  const LandlordPaymentScreen({super.key});

  @override
  State<LandlordPaymentScreen> createState() => _LandlordPaymentScreenState();
}

class _LandlordPaymentScreenState extends State<LandlordPaymentScreen> {
  // ── State ──────────────────────────────────────────
  bool _isLoading = true;
  bool _isAddingCard = false;
  bool _isProcessing = false;
  bool _paymentSuccess = false;
  String? _error;

  List<dynamic> _cards = [];
  String? _selectedCardId;

  static const double _setupFee = 49.99;

  @override
  void initState() {
    super.initState();
    _fetchCards();
  }

  // ─────────────────────────────────────────────────────────────
  // 1. Fetch saved cards from backend (which reads from Stripe)
  // GET /payments/cards
  // ─────────────────────────────────────────────────────────────
  Future<void> _fetchCards() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await ApiClient().dio.get(ApiConstants.paymentCards);
      final data = res.data;
      if (data['status'] == 'success') {
        final cards = List<dynamic>.from(data['cards'] ?? []);
        setState(() {
          _cards = cards;
          if (cards.isNotEmpty) {
            // Auto-select the default card
            final def = cards.firstWhere(
              (c) => c['is_default'] == true,
              orElse: () => cards.first,
            );
            _selectedCardId = def['id'] as String?;
          }
        });
      }
    } catch (e) {
      setState(
          () => _error = 'Could not load saved cards. Check your connection.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 2. Add a new card using Stripe PaymentSheet (SetupIntent mode)
  //    Backend → setup-intent → PaymentSheet → set default → refresh
  //
  //    POST /payments/setup-intent  returns:
  //      { client_secret, ephemeral_key, customer_id }
  //    POST /payments/cards/default { payment_method_id }
  // ─────────────────────────────────────────────────────────────
  Future<void> _openAddCardSheet() async {
    setState(() {
      _isAddingCard = true;
      _error = null;
    });
    try {
      // Step 1 — Get SetupIntent details from backend
      final res =
          await ApiClient().dio.post(ApiConstants.paymentSetupIntent);
      final setupClientSecret = res.data['client_secret'] as String;
      final ephemeralKey = res.data['ephemeral_key'] as String;
      final customerId = res.data['customer_id'] as String;

      // Step 2 — Initialize Stripe PaymentSheet in SetupIntent mode
      // This saves the card to the customer WITHOUT charging
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          setupIntentClientSecret: setupClientSecret,
          customerId: customerId,
          customerEphemeralKeySecret: ephemeralKey,
          merchantDisplayName: 'PropAdmin',
          style: ThemeMode.light,
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: Color(0xFF3949AB),
              background: Colors.white,
            ),
            shapes: PaymentSheetShape(
              borderRadius: 12,
            ),
          ),
        ),
      );

      // Step 3 — Present Stripe's native card UI (handles all validation)
      await Stripe.instance.presentPaymentSheet();

      // Step 4 — PaymentSheet succeeded → refresh card list from backend
      await _fetchCards();

      // Step 5 — Auto-select the newest (first) card and set as default
      if (_cards.isNotEmpty) {
        final newCard = _cards.first;
        final pmId = newCard['id'] as String;

        await ApiClient().dio.post(
          ApiConstants.paymentCardsDefault,
          data: {'payment_method_id': pmId},
        );

        // Refresh again to reflect default flag
        await _fetchCards();

        setState(() => _selectedCardId = pmId);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Card verified and saved successfully!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on StripeException catch (e) {
      // User cancelled or Stripe error
      if (e.error.code != FailureCode.Canceled) {
        setState(() => _error =
            e.error.localizedMessage ?? e.error.message ?? 'Card setup failed.');
      }
    } catch (e) {
      setState(() {
        _error = e is Exception
            ? e.toString().replaceAll('Exception: ', '')
            : 'An unexpected error occurred.';
      });
    } finally {
      if (mounted) setState(() => _isAddingCard = false);
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 3. Process payment via backend
  //    POST /payments/charge  { amount, payment_method_id, type }
  //    (payment is SIMULATED — no real charge for now)
  // ─────────────────────────────────────────────────────────────
  Future<void> _processPayment() async {
    if (_selectedCardId == null) {
      setState(() => _error = 'Please select or add a card first.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = null;
    });
    try {
      // Send payment request to backend
      final res = await ApiClient().dio.post(
        ApiConstants.paymentCharge,
        data: {
          'amount': _setupFee,
          'payment_method_id': _selectedCardId,
          'type': 'setup',
        },
      );
      
      if (res.data['status'] == 'success') {
        setState(() => _paymentSuccess = true);
        const storage = FlutterSecureStorage();
        await storage.write(key: 'has_paid_setup', value: 'true');
        
        await Future.delayed(const Duration(milliseconds: 1200));
        if (mounted) {
          Navigator.pushNamedAndRemoveUntil(
              context, '/landlord_home', (_) => false);
        }
      } else {
        throw Exception(res.data['message'] ?? 'Payment Failed');
      }
    } catch (e) {
      setState(() {
        _error = e is Exception
            ? e.toString().replaceAll('Exception: ', '')
            : 'Payment failed. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 4. Delete a saved card
  //    DELETE /payments/cards/:id
  // ─────────────────────────────────────────────────────────────
  Future<void> _deleteCard(String id) async {
    try {
      await ApiClient().dio.delete(ApiConstants.paymentCardDelete(id));
      if (_selectedCardId == id) setState(() => _selectedCardId = null);
      await _fetchCards();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Failed to remove card.'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────
  String _brandLabel(String? brand) {
    switch ((brand ?? '').toLowerCase()) {
      case 'visa': return 'VISA';
      case 'mastercard': return 'MC';
      case 'amex': return 'AMEX';
      case 'discover': return 'DISC';
      default: return '••••';
    }
  }

  Color _brandColor(String? brand) {
    switch ((brand ?? '').toLowerCase()) {
      case 'visa': return const Color(0xFF1A1F71);
      case 'mastercard': return const Color(0xFFEB001B);
      case 'amex': return const Color(0xFF007BC1);
      case 'discover': return const Color(0xFFFF6600);
      default: return Colors.blueGrey;
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        title: const Text('Account Activation',
            style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A237E),
        surfaceTintColor: Colors.white,
      ),
      body: _paymentSuccess ? _buildSuccess() : _buildBody(),
    );
  }

  // ── Success ───────────────────────────────────────
  Widget _buildSuccess() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
                color: Colors.green.shade50, shape: BoxShape.circle),
            child:
                const Icon(Icons.check_circle, color: Colors.green, size: 80),
          ),
          const SizedBox(height: 24),
          const Text('Payment Successful! 🎉',
              style:
                  TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Taking you to your dashboard...',
              style:
                  TextStyle(color: Colors.grey.shade600, fontSize: 15)),
          const SizedBox(height: 28),
          const CircularProgressIndicator(color: Colors.green),
        ],
      ),
    );
  }

  // ── Main body ─────────────────────────────────────
  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          if (_error != null) _buildError(),
          const Text('Payment Method',
              style:
                  TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          if (_isLoading)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator()))
          else ...[
            if (_cards.isEmpty) _buildEmptyState(),
            ..._cards.map(_buildCardTile),
            const SizedBox(height: 12),
            _buildAddCardButton(),
          ],

          const SizedBox(height: 28),
          if (!_isLoading) _buildPayButton(),
          const SizedBox(height: 16),
          _buildSecureBadge(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── Header ────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A237E), Color(0xFF3949AB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle),
              child: const Icon(Icons.verified_outlined,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text("You're Approved! 🎉",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
            ),
          ]),
          const SizedBox(height: 12),
          const Text(
            'Complete the one-time setup fee to activate your landlord account.',
            style:
                TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 16),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('One-time Setup Fee',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
                Text('\$${_setupFee.toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Error ─────────────────────────────────────────
  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(children: [
        Icon(Icons.error_outline, color: Colors.red.shade700),
        const SizedBox(width: 8),
        Expanded(
            child: Text(_error!,
                style: TextStyle(color: Colors.red.shade700))),
        IconButton(
          icon: Icon(Icons.close, color: Colors.red.shade400, size: 18),
          onPressed: () => setState(() => _error = null),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ]),
    );
  }

  // ── Empty state ───────────────────────────────────
  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Row(children: [
        Icon(Icons.credit_card_off_outlined,
            color: Colors.blue.shade400, size: 30),
        const SizedBox(width: 12),
        const Expanded(
          child: Text('No saved cards found.\nAdd a card to continue.',
              style: TextStyle(fontSize: 14, height: 1.4)),
        ),
      ]),
    );
  }

  // ── Card tile ─────────────────────────────────────
  Widget _buildCardTile(dynamic card) {
    final isSelected = _selectedCardId == card['id'];
    final brand = card['brand']?.toString();

    return GestureDetector(
      onTap: () => setState(() => _selectedCardId = card['id'] as String?),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE8EAF6) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF3949AB)
                : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color:
                        const Color(0xFF3949AB).withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : [],
        ),
        child: Row(children: [
          // Brand badge
          Container(
            width: 50,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: _brandColor(brand),
                borderRadius: BorderRadius.circular(6)),
            child: Text(_brandLabel(brand),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 10)),
          ),
          const SizedBox(width: 14),
          // Card info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•••• •••• •••• ${card['last4'] ?? '****'}',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                    'Expires ${card['exp_month']}/${card['exp_year']}',
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 12)),
              ],
            ),
          ),
          // Default badge
          if (card['is_default'] == true)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8)),
              child: Text('Default',
                  style: TextStyle(
                      color: Colors.green.shade700,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ),
          // Delete
          IconButton(
            icon: Icon(Icons.delete_outline,
                color: Colors.red.shade300, size: 20),
            onPressed: () => _confirmDelete(card['id'] as String),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
          // Selection circle
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected
                  ? const Color(0xFF3949AB)
                  : Colors.transparent,
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF3949AB)
                    : Colors.grey.shade400,
                width: 2,
              ),
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 14)
                : null,
          ),
        ]),
      ),
    );
  }

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Card'),
        content: const Text('Remove this card?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteCard(id);
            },
            child:
                const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // ── Add card button ───────────────────────────────
  Widget _buildAddCardButton() {
    return OutlinedButton.icon(
      onPressed: _isAddingCard ? null : _openAddCardSheet,
      icon: _isAddingCard
          ? const SizedBox(
              width: 18,
              height: 18,
              child:
                  CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.add_card_outlined),
      label: Text(_isAddingCard
          ? 'Opening Stripe...'
          : _cards.isEmpty
              ? 'Add a Card to Continue'
              : 'Add New Card'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        side: const BorderSide(color: Color(0xFF3949AB), width: 1.5),
        foregroundColor: const Color(0xFF3949AB),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── Pay button ────────────────────────────────────
  Widget _buildPayButton() {
    return ElevatedButton(
      onPressed: (_isProcessing || _selectedCardId == null)
          ? null
          : _processPayment,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        backgroundColor: const Color(0xFF1A237E),
        disabledBackgroundColor: Colors.grey.shade300,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 2,
      ),
      child: _isProcessing
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2.5))
          : Text(
              _selectedCardId == null
                  ? 'Select a Card to Pay'
                  : 'Pay \$${_setupFee.toStringAsFixed(2)}',
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
    );
  }

  // ── Secure badge ──────────────────────────────────
  Widget _buildSecureBadge() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 4),
        Text('Payments secured by Stripe',
            style:
                TextStyle(color: Colors.grey.shade500, fontSize: 12)),
      ],
    );
  }
}
