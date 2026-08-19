import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tenant_and_landlord_application/provider/screens_provider.dart';
import 'package:tenant_and_landlord_application/provider/home_dashboard_provider.dart';
import 'package:tenant_and_landlord_application/provider/screens_state.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  final TextEditingController _firstNameCtrl = TextEditingController();
  final TextEditingController _lastNameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();

  XFile? _newAvatar;
  Uint8List? _newAvatarBytes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(userProfileProvider);
      if (!state.isLoading && state.id.isNotEmpty) {
        _populateFields(state);
      }
    });
  }

  void _populateFields(UserProfileState state) {
    _emailCtrl.text = state.email;
    _phoneCtrl.text = state.phone;
    final nameParts = state.displayName.split(' ');
    _firstNameCtrl.text = nameParts.isNotEmpty ? nameParts.first : '';
    _lastNameCtrl.text = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';
  }

  Future<void> _pickAvatar() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800, maxHeight: 800);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _newAvatar = image;
        _newAvatarBytes = bytes;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final notifier = ref.read(userProfileProvider.notifier);

    try {
      await notifier.updateProfile({
        'firstName': _firstNameCtrl.text.trim(),
        'lastName': _lastNameCtrl.text.trim(),
        'phoneNumber': _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim(), // It won't update in DB if we don't map it correctly, but let's send it
        'legal_first_name': _firstNameCtrl.text.trim(),
        'legal_last_name': _lastNameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'display_name': '${_firstNameCtrl.text.trim()} ${_lastNameCtrl.text.trim()}',
      });

      if (_newAvatarBytes != null && _newAvatar != null) {
        await notifier.uploadAvatar(_newAvatarBytes!, _newAvatar!.name);
        ref.read(homeDashboardProvider.notifier).loadProfile();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully'), backgroundColor: Color(0xFF27AE60)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(userProfileProvider, (UserProfileState? previous, UserProfileState next) {
      if ((previous == null || previous.isLoading) && !next.isLoading && next.id.isNotEmpty) {
        _populateFields(next);
      }
    });

    final state = ref.watch(userProfileProvider);
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final pad = w * 0.05;

    final bool isLandlord = state.roles.contains('landlord') || state.roles.contains('property_manager');
    final bool isVendor = state.roles.contains('vendor');
    final bool isTenant = state.roles.contains('tenant') || (!isLandlord && !isVendor);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: state.isLoading && state.id.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                _buildAppBar(w, state.avatarUrl),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(pad),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildAvatarSection(w, state.avatarUrl),
                          const SizedBox(height: 32),
                          _SectionTitle(title: 'Personal Information', w: w),
                          const SizedBox(height: 16),
                          _buildEditableCard(w),
                          const SizedBox(height: 32),
                          
                          if (isTenant) ...[
                            _SectionTitle(title: 'Documents', w: w),
                            const SizedBox(height: 16),
                            _buildTenantDocuments(w),
                            const SizedBox(height: 24),
                            _buildTenantMemos(w),
                            const SizedBox(height: 32),
                          ],

                          if (isLandlord || isVendor) ...[
                            _SectionTitle(title: 'Settings', w: w),
                            const SizedBox(height: 16),
                            _buildBankSettingsCard(w),
                            const SizedBox(height: 32),
                          ],

                          _buildLogoutButton(w),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildAppBar(double w, String currentAvatar) {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      backgroundColor: AppColors.white,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: EdgeInsets.only(left: w * 0.05, bottom: 16),
        title: Text(
          'Profile',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection(double w, String currentAvatar) {
    return Center(
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: AppColors.primary.withValues(alpha: 0.1), blurRadius: 15, spreadRadius: 2)
              ],
            ),
            child: CircleAvatar(
              radius: w * 0.14,
              backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
              backgroundImage: _newAvatarBytes != null
                  ? MemoryImage(_newAvatarBytes!)
                  : (currentAvatar.isNotEmpty ? NetworkImage(currentAvatar) : null) as ImageProvider?,
              child: _newAvatarBytes == null && currentAvatar.isEmpty
                  ? Icon(Icons.person, size: w * 0.12, color: AppColors.secondary)
                  : null,
            ),
          ),
          Positioned(
            bottom: 4,
            right: 4,
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: const Icon(Icons.edit_rounded, size: 16, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableCard(double w) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 4)),
        ],
      ),
      padding: EdgeInsets.all(w * 0.05),
      child: Column(
        children: [
          _buildTextField('First Name', _firstNameCtrl, Icons.person_outline),
          const SizedBox(height: 16),
          _buildTextField('Last Name', _lastNameCtrl, Icons.person_outline),
          const SizedBox(height: 16),
          _buildTextField('Phone Number', _phoneCtrl, Icons.phone_outlined),
          const SizedBox(height: 16),
          _buildTextField('Email Address', _emailCtrl, Icons.email_outlined, readOnly: true),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveProfile,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isSaving
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Save Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController ctrl, IconData icon, {bool readOnly = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: ctrl,
          readOnly: readOnly,
          style: TextStyle(color: readOnly ? AppColors.textHint : AppColors.textPrimary, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: AppColors.secondary, size: 20),
            filled: true,
            fillColor: readOnly ? AppColors.inputBg : AppColors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          validator: readOnly ? null : (v) => v == null || v.trim().isEmpty ? 'Required' : null,
        ),
      ],
    );
  }

  Widget _buildTenantDocuments(double w) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          _ListRow(
            icon: Icons.description_outlined,
            title: 'My Lease Agreement',
            subtitle: 'Active',
            onTap: () => Navigator.pushNamed(context, '/tenant_lease'),
          ),
          Divider(height: 1, color: AppColors.border, indent: w * 0.15),
          _ListRow(
            icon: Icons.receipt_long_outlined,
            title: 'Payment History',
            subtitle: 'View recent payments',
            onTap: () => Navigator.pushNamed(context, '/tenant_pay_rent'),
          ),
          Divider(height: 1, color: AppColors.border, indent: w * 0.15),
          _ListRow(
            icon: Icons.favorite_border_rounded,
            title: 'Saved Properties',
            subtitle: 'Homes you liked',
            onTap: () => Navigator.pushNamed(context, '/tenant_saved_properties'),
          ),
        ],
      ),
    );
  }

  Widget _buildTenantMemos(double w) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.2), blurRadius: 15, offset: const Offset(0, 4)),
        ],
      ),
      padding: EdgeInsets.all(w * 0.05),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.note_alt_outlined, color: Colors.white, size: 28),
          ),
          SizedBox(width: w * 0.04),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Memos', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                SizedBox(height: 4),
                Text('Notes, requests, and follow-ups', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).clearSnackBars();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Opening Memo Editor...')));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: const Text('+ Add', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildBankSettingsCard(double w) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 4)),
        ],
      ),
      child: _ListRow(
        icon: Icons.account_balance_outlined,
        title: 'Bank Payout Settings',
        subtitle: 'Manage how you receive funds',
        onTap: () => Navigator.pushNamed(context, '/landlord_payout_settings'),
      ),
    );
  }

  Widget _buildLogoutButton(double w) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton.icon(
        onPressed: () async {
          await ApiClient().clearToken();
          if (!mounted) return;
          Navigator.pushNamedAndRemoveUntil(context, '/role_selection', (route) => false);
        },
        icon: const Icon(Icons.logout_rounded, size: 20),
        label: const Text('Log Out', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: const BorderSide(color: AppColors.error, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final double w;
  const _SectionTitle({required this.title, required this.w});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _ListRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ListRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.secondary, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint, size: 24),
          ],
        ),
      ),
    );
  }
}
