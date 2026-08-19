import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';

class TenantScreeningApplyScreen extends StatefulWidget {
  const TenantScreeningApplyScreen({super.key});

  @override
  State<TenantScreeningApplyScreen> createState() => _TenantScreeningApplyScreenState();
}

class _TenantScreeningApplyScreenState extends State<TenantScreeningApplyScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  // Form Controllers
  final _fullNameCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _employerCtrl = TextEditingController();
  final _incomeCtrl = TextEditingController();
  final _emergencyNameCtrl = TextEditingController();
  final _emergencyPhoneCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      final resp = await ApiClient().dio.get(ApiConstants.me);
      if (resp.statusCode == 200 && resp.data['success'] == true) {
        final userData = resp.data['data'];
        if (userData != null) {
          if (mounted) {
            setState(() {
              _fullNameCtrl.text = userData['display_name'] ?? userData['legal_first_name'] ?? '';
              _emailCtrl.text = userData['email'] ?? '';
              // Optional fields if backend provides them in user profile:
              // _dobCtrl.text = userData['date_of_birth'] ?? '';
              // _employerCtrl.text = userData['current_employer'] ?? '';
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Could not pre-fill user data: $e');
    }
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _dobCtrl.dispose();
    _emailCtrl.dispose();
    _employerCtrl.dispose();
    _incomeCtrl.dispose();
    _emergencyNameCtrl.dispose();
    _emergencyPhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitDraft() async {
    if (!_formKey.currentState!.validate()) return;

    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final propertyId = args?['propertyId']?.toString();
    final unitId = args?['unitId']?.toString();
    final landlordId = args?['landlordId']?.toString();
    final propertyName = args?['propertyName']?.toString() ?? 'Property';
    final unitName = args?['unitName']?.toString() ?? 'Unit';

    if (propertyId == null || unitId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Missing property or unit info. Please try again.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final resp = await ApiClient().dio.post(
        ApiConstants.applicationDraft,
        data: {
          'unitId': unitId,
          'propertyId': propertyId,
          'landlordId': landlordId,
          'step': 'personal_info',
          'personalInfo': {
            'fullName': _fullNameCtrl.text.trim(),
            'dateOfBirth': _dobCtrl.text.trim(),
            'email': _emailCtrl.text.trim(),
          },
          'incomeEmployment': {
            'currentEmployer': _employerCtrl.text.trim(),
            'monthlyIncome': double.tryParse(_incomeCtrl.text.trim()) ?? 0,
          },
          'referencesData': {
            'emergencyContactName': _emergencyNameCtrl.text.trim(),
            'emergencyContactPhone': _emergencyPhoneCtrl.text.trim(),
          },
        },
      );

      if (resp.statusCode == 200 && resp.data['success'] == true) {
        final applicationId = resp.data['data']?['id']?.toString() ?? resp.data['data']?['application_id']?.toString();
        if (!mounted) return;
        Navigator.pushNamed(
          context,
          AppRoutes.applicationCheckout,
          arguments: {
            'applicationId': applicationId,
            'propertyId': propertyId,
            'unitId': unitId,
            'propertyName': propertyName,
            'unitName': unitName,
          },
        );
      } else {
        throw Exception(resp.data?['message'] ?? 'Failed to save draft');
      }
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?['message']?.toString() ?? 'Could not save application. Please try again.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final propertyName = args?['propertyName']?.toString() ?? 'Property';
    final unitName = args?['unitName']?.toString() ?? 'Unit';

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: const Text(
          'Apply for Screening',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 18),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(w * 0.05),
          children: [
            // Property Info Banner
            Container(
              padding: EdgeInsets.all(w * 0.04),
              margin: EdgeInsets.only(bottom: w * 0.05),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(w * 0.025),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.apartment_rounded, color: AppColors.primary, size: w * 0.06),
                  ),
                  SizedBox(width: w * 0.03),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(propertyName, style: TextStyle(fontSize: w * 0.038, fontWeight: FontWeight.w700, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text('Unit $unitName', style: TextStyle(fontSize: w * 0.032, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            _sectionTitle('Personal Information', w),
            SizedBox(height: w * 0.03),
            _buildField('Full Legal Name', _fullNameCtrl, w, validator: (v) => (v?.isEmpty ?? true) ? 'Required' : null),
            SizedBox(height: w * 0.04),
            _buildField('Date of Birth', _dobCtrl, w, hint: 'DD/MM/YYYY', suffix: Icons.calendar_today_rounded, isDate: true),
            SizedBox(height: w * 0.04),
            _buildField('Email Address', _emailCtrl, w, keyboard: TextInputType.emailAddress, validator: (v) {
              if (v == null || v.isEmpty) return 'Required';
              if (!RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) return 'Enter a valid email';
              return null;
            }),

            SizedBox(height: w * 0.06),
            _sectionTitle('Employment & Income', w),
            SizedBox(height: w * 0.03),
            _buildField('Current Employer', _employerCtrl, w),
            SizedBox(height: w * 0.04),
            _buildField('Monthly Income', _incomeCtrl, w, keyboard: TextInputType.number, prefix: '\$ ', hint: '0.00'),

            SizedBox(height: w * 0.06),
            _sectionTitle('Emergency Contact', w),
            SizedBox(height: w * 0.03),
            _buildField('Contact Name & Relationship', _emergencyNameCtrl, w),
            SizedBox(height: w * 0.04),
            _buildField('Contact Phone Number', _emergencyPhoneCtrl, w, keyboard: TextInputType.phone),

            SizedBox(height: w * 0.06),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.security_rounded, color: AppColors.primary),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'By submitting, you authorize the landlord to conduct a credit and background check.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: w * 0.04),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(w * 0.05, w * 0.04, w * 0.05, w * 0.06),
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -4))],
        ),
        child: ElevatedButton(
          onPressed: _isSubmitting ? null : _submitDraft,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            minimumSize: Size(double.infinity, w * 0.14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          child: _isSubmitting
              ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : Text('Continue to Checkout', style: TextStyle(fontSize: w * 0.04, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, double w) => Text(
        title,
        style: TextStyle(fontSize: w * 0.042, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      );

  Widget _buildField(
    String label,
    TextEditingController ctrl,
    double w, {
    TextInputType keyboard = TextInputType.text,
    String? hint,
    String? prefix,
    IconData? suffix,
    bool isDate = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboard,
      readOnly: isDate,
      onTap: isDate
          ? () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime(2000),
                firstDate: DateTime(1940),
                lastDate: DateTime.now(),
                builder: (ctx, child) => Theme(
                  data: Theme.of(ctx).copyWith(
                    colorScheme: const ColorScheme.light(primary: AppColors.primary, onPrimary: Colors.white, onSurface: AppColors.textPrimary),
                  ),
                  child: child!,
                ),
              );
              if (picked != null) {
                ctrl.text = '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
              }
            }
          : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: prefix,
        labelStyle: TextStyle(fontSize: w * 0.036, color: AppColors.textSecondary),
        suffixIcon: suffix != null ? Icon(suffix, color: AppColors.primary, size: w * 0.05) : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error)),
        filled: true,
        fillColor: AppColors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: w * 0.04, vertical: w * 0.038),
      ),
      validator: validator,
    );
  }
}
