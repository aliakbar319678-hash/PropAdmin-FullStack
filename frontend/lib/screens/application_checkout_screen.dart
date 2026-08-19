import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/fake_payment_sheet.dart';

class ApplicationCheckoutScreen extends StatefulWidget {
  const ApplicationCheckoutScreen({super.key});

  @override
  State<ApplicationCheckoutScreen> createState() => _ApplicationCheckoutScreenState();
}

class _ApplicationCheckoutScreenState extends State<ApplicationCheckoutScreen> {
  bool _isLoading = false;
  String? _errorMsg;

  /// Full application submission flow:
  /// 1. POST /applications/:id/submit  — finalise the draft
  /// 2. POST /applications/:id/screening — charge $50 screening fee
  Future<void> _submitApplication() async {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final applicationId = args?['applicationId']?.toString();
    final propertyId = args?['propertyId']?.toString();
    final unitId = args?['unitId']?.toString();

    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    try {
      // ── Step 1: Submit draft application ──────────────────────────────────
      String? finalAppId = applicationId;

      if (finalAppId != null && finalAppId.isNotEmpty) {
        final submitResp = await ApiClient().dio.post(
          ApiConstants.applicationSubmit(finalAppId),
        );
        if (submitResp.statusCode != 200 || submitResp.data['success'] != true) {
          throw Exception(submitResp.data?['message'] ?? 'Failed to submit application');
        }
      } else if (propertyId != null && unitId != null) {
        final draftResp = await ApiClient().dio.post(
          ApiConstants.applicationDraft,
          data: {'unitId': unitId, 'propertyId': propertyId, 'step': 'personal_info'},
        );
        if (draftResp.statusCode == 200 && draftResp.data['success'] == true) {
          finalAppId = draftResp.data['data']?['id']?.toString();
          if (finalAppId != null) {
            await ApiClient().dio.post(ApiConstants.applicationSubmit(finalAppId));
          }
        }
      }

      setState(() => _isLoading = false);

      // ── Step 2: Check if tenant has already paid Screening Fee ──────────────
      final checkRes = await ApiClient().dio.get('/payments/check/screening_fee');
      final bool alreadyPaid = false; // Forced false to always show payment screen as requested

      if (alreadyPaid) {
        // Skip payment sheet, show success dialog directly
        if (!mounted) return;
        _showSuccessDialog();
      } else {
        // Open Fake Payment Sheet for $50 screening fee
        if (!mounted) return;
        FakePaymentSheet.show(
          context,
          title: 'Tenant Screening Fee',
          amount: 50.00,
          paymentType: 'screening_fee',
          description: 'One-time application screening fee',
          metadata: {'applicationId': finalAppId},
          onSuccess: (txnId) {
            _showSuccessDialog();
          },
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() { _isLoading = false; _errorMsg = e.toString(); });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 40),
            ),
            const SizedBox(height: 20),
            const Text(
              'Application Submitted!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            const Text(
              'Your screening fee of \$50 has been processed. The landlord will review your application shortly.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/my-applications',
                  (route) => route.isFirst,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('View My Applications', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final pad = w * 0.05;

    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final propertyName = args?['propertyName']?.toString() ?? 'Selected Property';
    final unitName = args?['unitName']?.toString() ?? 'Selected Unit';

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: Text(
          'Application & Screening',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: w * 0.045),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Property Card ───────────────────────────────────────────────
            Container(
              padding: EdgeInsets.all(w * 0.05),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(w * 0.03),
                        decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                        child: Icon(Icons.apartment_rounded, color: AppColors.primary, size: w * 0.08),
                      ),
                      SizedBox(width: w * 0.04),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(propertyName, style: TextStyle(fontSize: w * 0.042, fontWeight: FontWeight.w700, color: AppColors.textPrimary), maxLines: 2, overflow: TextOverflow.ellipsis),
                            SizedBox(height: 4),
                            Text('Unit $unitName', style: TextStyle(fontSize: w * 0.035, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: w * 0.05),
                  const Divider(color: AppColors.border),
                  SizedBox(height: w * 0.04),

                  // ── What's Included ───────────────────────────────────────
                  Text('What\'s Included', style: TextStyle(fontSize: w * 0.04, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  SizedBox(height: w * 0.03),
                  ...[
                    (Icons.credit_score_rounded, 'Credit Check', 'Full credit history report'),
                    (Icons.manage_search_rounded, 'Background Check', 'Criminal & eviction history'),
                    (Icons.work_history_rounded, 'Income Verification', 'Employment & income check'),
                  ].map((item) => Padding(
                        padding: EdgeInsets.only(bottom: w * 0.025),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(w * 0.02),
                              decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), shape: BoxShape.circle),
                              child: Icon(item.$1, color: Colors.green, size: w * 0.045),
                            ),
                            SizedBox(width: w * 0.03),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.$2, style: TextStyle(fontSize: w * 0.036, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                  Text(item.$3, style: TextStyle(fontSize: w * 0.03, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )),

                  const Divider(color: AppColors.border),
                  SizedBox(height: w * 0.04),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Non-refundable Screening Fee:', style: TextStyle(fontSize: w * 0.038, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      Text('\$50.00', style: TextStyle(fontSize: w * 0.055, fontWeight: FontWeight.w800, color: AppColors.primary)),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(height: w * 0.06),

            // ── Payment Method ──────────────────────────────────────────────
            Text('Payment Method', style: TextStyle(fontSize: w * 0.042, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            SizedBox(height: w * 0.03),
            Container(
              padding: EdgeInsets.all(w * 0.04),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(w * 0.025),
                    decoration: BoxDecoration(color: const Color(0xFF1A1F71).withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                    child: Icon(Icons.credit_card_rounded, color: const Color(0xFF1A1F71), size: w * 0.06),
                  ),
                  SizedBox(width: w * 0.03),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Visa •••• 4242', style: TextStyle(fontSize: w * 0.038, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                        Text('Expires 12/26', style: TextStyle(fontSize: w * 0.03, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Icon(Icons.check_circle_rounded, color: AppColors.primary, size: w * 0.06),
                ],
              ),
            ),

            if (_errorMsg != null) ...[
              SizedBox(height: w * 0.04),
              Container(
                padding: EdgeInsets.all(w * 0.04),
                decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.error.withValues(alpha: 0.3))),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.error),
                    SizedBox(width: w * 0.03),
                    Expanded(child: Text(_errorMsg!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                  ],
                ),
              ),
            ],

            SizedBox(height: w * 0.1),

            // ── Submit Button ───────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: w * 0.145,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitApplication,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                          SizedBox(width: 12),
                          Text('Processing...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
                        ],
                      )
                    : Text(
                        'Pay \$50 & Submit Application',
                        style: TextStyle(fontSize: w * 0.042, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
              ),
            ),
            SizedBox(height: w * 0.04),
            Center(
              child: Text(
                '🔒 Secured by Stripe. Your payment info is never stored.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: w * 0.03, color: AppColors.textHint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
