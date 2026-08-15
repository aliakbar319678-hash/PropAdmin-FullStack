import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:tenant_and_landlord_application/core/router/app_navigator.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_primary_button.dart';
import 'package:tenant_and_landlord_application/provider/auth_provider.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';

final roleSelectionProvider = StateProvider<String?>((ref) => null);
final roleSelectionLoadingProvider = StateProvider<bool>((ref) => true);

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkToken());
  }

  Future<void> _checkToken() async {
    final token = await ApiClient().getToken();
    if (token != null && token.isNotEmpty) {
      try {
        final response = await ApiClient().dio.get(ApiConstants.me);
        if (response.statusCode == 200) {
          final data = response.data['data'];
          final List roles = data['roles'] ?? [];
          String role = 'tenant';
          String kycStatus = 'unverified';
          if (roles.isNotEmpty) {
            final primaryRoleObj = roles.firstWhere(
              (r) => r['is_primary'] == true,
              orElse: () => roles.first,
            );
            role = primaryRoleObj['role'] ?? 'tenant';
          }
          kycStatus = data['kyc_status'] ?? 'unverified';

          if (!mounted) return;

          if (role == 'landlord' || role == 'property_manager') {
            if (kycStatus == 'verified' || kycStatus == 'approved') {
              AppNavigator.pushReplacementNamed(context, AppRoutes.verificationSuccess);
            } else if (kycStatus == 'rejected') {
              AppNavigator.pushReplacementNamed(context, AppRoutes.accountStatus);
            } else if (kycStatus == 'reviewing') {
              AppNavigator.pushReplacementNamed(context, AppRoutes.landlordPendingApproval);
            } else {
              AppNavigator.pushReplacementNamed(context, AppRoutes.landlordOnboarding);
            }
          } else if (role == 'vendor') {
            if (kycStatus == 'verified' || kycStatus == 'approved') {
              AppNavigator.pushReplacementNamed(context, AppRoutes.vendorHome);
            } else if (kycStatus == 'rejected' || kycStatus == 'reviewing' || kycStatus == 'in_review') {
              AppNavigator.pushReplacementNamed(context, AppRoutes.accountStatus);
            } else {
              AppNavigator.pushReplacementNamed(context, AppRoutes.vendorOnboarding);
            }
          } else {
            final profile = data['profile'] ?? {};
            final bool onboardingCompleted = profile['onboarding_completed'] ?? false;
            final int onboardingStep = profile['onboarding_step'] ?? 1;

            if (!onboardingCompleted && onboardingStep < 5) {
              AppNavigator.pushReplacementNamed(context, AppRoutes.basicProfile);
            } else {
              if (kycStatus == 'verified' || kycStatus == 'approved') {
                AppNavigator.pushReplacementNamed(context, AppRoutes.home);
              } else {
                AppNavigator.pushReplacementNamed(context, AppRoutes.accountStatus);
              }
            }
          }
        }
      } catch (e) {
        if (mounted) ref.read(roleSelectionLoadingProvider.notifier).state = false;
      }
    } else {
      if (mounted) ref.read(roleSelectionLoadingProvider.notifier).state = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(roleSelectionLoadingProvider);

    if (isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;
    final pad = w * 0.06;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: h * 0.02),

              if (Navigator.canPop(context)) ...[
                GestureDetector(
                  onTap: () => AppNavigator.pop(context),
                  child: Container(
                    width: w * 0.1,
                    height: w * 0.1,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColors.textPrimary,
                        size: 16,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: h * 0.02),
              ] else ...[
                SizedBox(height: h * 0.04),
              ],

              Text(
                'Choose your Portal',
                style: TextStyle(
                  fontSize: w * 0.075,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: h * 0.01),
              Text(
                'Select the portal that fits your needs. You can switch portals later in settings.',
                style: TextStyle(
                  fontSize: w * 0.037,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),

              SizedBox(height: h * 0.03),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const _RoleCard(
                        role: 'tenant',
                        title: 'Tenant Portal',
                        desc: 'Browse property listings, pay rent online, submit maintenance requests, and chat with your landlord.',
                        icon: Icons.key_rounded,
                      ),
                      SizedBox(height: h * 0.015),
                      const _RoleCard(
                        role: 'landlord',
                        title: 'Landlord Portal',
                        desc: 'List properties, manage occupancy, track lease agreements, receive rent, and coordinate vendor bids.',
                        icon: Icons.apartment_rounded,
                      ),
                      SizedBox(height: h * 0.015),
                      const _RoleCard(
                        role: 'vendor',
                        title: 'Vendor Portal',
                        desc: 'Onboard your service business, bid on open work orders, track job timelines on-site, and manage payouts.',
                        icon: Icons.build_rounded,
                      ),
                      SizedBox(height: h * 0.02),
                    ],
                  ),
                ),
              ),

              Consumer(
                builder: (context, ref, _) {
                  final selectedRole = ref.watch(roleSelectionProvider);
                  return TLPrimaryButton(
                    label: 'Continue',
                    onTap: selectedRole != null
                        ? () {
                            ref.read(registerProvider.notifier).updateSelectedRole(selectedRole);
                            AppNavigator.toWelcome(context);
                          }
                        : null,
                  );
                },
              ),
              SizedBox(height: h * 0.02),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends ConsumerWidget {
  final String role;
  final String title;
  final String desc;
  final IconData icon;

  const _RoleCard({
    required this.role,
    required this.title,
    required this.desc,
    required this.icon,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSelected = ref.watch(roleSelectionProvider.select((selected) => selected == role));
    final size = MediaQuery.of(context).size;
    final w = size.width;

    return GestureDetector(
      onTap: () => ref.read(roleSelectionProvider.notifier).state = role,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: EdgeInsets.all(w * 0.045),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.04) : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected ? AppColors.primary.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: w * 0.12,
              height: w * 0.12,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary.withValues(alpha: 0.12) : AppColors.scaffoldBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                size: w * 0.06,
              ),
            ),
            SizedBox(width: w * 0.035),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: w * 0.042,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? AppColors.primary : AppColors.textPrimary,
                        ),
                      ),
                      Container(
                        width: w * 0.05,
                        height: w * 0.05,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.5),
                            width: isSelected ? 5 : 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: w * 0.015),
                  Text(
                    desc,
                    style: TextStyle(
                      fontSize: w * 0.032,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
