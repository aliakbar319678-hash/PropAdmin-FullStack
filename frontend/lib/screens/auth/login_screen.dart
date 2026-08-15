import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/core/router/app_navigator.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:tenant_and_landlord_application/provider/auth_provider.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_input_field.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_primary_button.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(registerProvider.notifier).setLoginMode(true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;
    final pad = w * 0.06;

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header Area ─────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: pad,
                vertical: h * 0.025,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (Navigator.canPop(context)) {
                            AppNavigator.pop(context);
                          } else {
                            AppNavigator.toWelcome(context);
                          }
                        },
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: AppColors.white,
                          size: w * 0.05,
                        ),
                      ),
                      SizedBox(width: w * 0.03),
                      Text(
                        'Sign In',
                        style: TextStyle(
                          fontSize: w * 0.048,
                          fontWeight: FontWeight.w600,
                          color: AppColors.white,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: h * 0.02),
                  Text(
                    'WELCOME BACK',
                    style: TextStyle(
                      fontSize: w * 0.038,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                      letterSpacing: 1.5,
                    ),
                  ),
                  SizedBox(height: h * 0.008),
                  Text(
                    'Sign in to access your smart rental ecosystem\nand manage everything in one place.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: w * 0.033,
                      color: AppColors.white.withValues(alpha: 0.65),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            // ── White Card Form ─────────────────────
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: pad, vertical: h * 0.03),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Role indicator pill
                      Consumer(
                        builder: (context, ref, _) {
                          final selectedRole = ref.watch(registerProvider.select((s) => s.selectedRole));
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.secondary.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_user_rounded,
                                  color: AppColors.secondary,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Portal: $selectedRole',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      SizedBox(height: h * 0.02),

                      // Email Field
                      Consumer(
                        builder: (context, ref, _) {
                          final notif = ref.read(registerProvider.notifier);
                          final emailError = ref.watch(registerProvider.select((s) => s.emailError));
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Email Address',
                                style: TextStyle(
                                  fontSize: w * 0.034,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TLInputField(
                                hint: 'name@example.com',
                                prefixIcon: Icons.mail_outline_rounded,
                                keyboardType: TextInputType.emailAddress,
                                errorText: emailError,
                                onChanged: notif.updateEmail,
                              ),
                            ],
                          );
                        },
                      ),

                      SizedBox(height: h * 0.02),

                      // Password Field
                      Consumer(
                        builder: (context, ref, _) {
                          final notif = ref.read(registerProvider.notifier);
                          final passError = ref.watch(registerProvider.select((s) => s.passwordError));
                          final obscure = ref.watch(registerProvider.select((s) => s.obscurePassword));
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Password',
                                style: TextStyle(
                                  fontSize: w * 0.034,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TLInputField(
                                hint: '••••••••••••',
                                prefixIcon: Icons.lock_outline_rounded,
                                obscure: obscure,
                                errorText: passError,
                                onChanged: notif.updatePassword,
                                suffixIcon: GestureDetector(
                                  onTap: notif.toggleObscure,
                                  child: Icon(
                                    obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                    color: AppColors.textSecondary,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),

                      SizedBox(height: h * 0.015),

                      // Forgot Password
                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: () => AppNavigator.pushNamed(context, AppRoutes.forgotPassword),
                          child: Text(
                            'Forgot Password?',
                            style: TextStyle(
                              fontSize: w * 0.033,
                              fontWeight: FontWeight.w600,
                              color: AppColors.secondary,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: h * 0.025),

                      // Submit Login Button
                      Consumer(
                        builder: (context, ref, _) {
                          final isLoading = ref.watch(registerProvider.select((s) => s.isLoading));
                          final notif = ref.read(registerProvider.notifier);

                          return TLPrimaryButton(
                            label: 'Sign In',
                            isLoading: isLoading,
                            trailing: const Icon(
                              Icons.arrow_forward_rounded,
                              color: AppColors.white,
                              size: 18,
                            ),
                            onTap: () async {
                              FocusScope.of(context).unfocus();
                              final success = await notif.submit();
                              if (!context.mounted) return;

                              final freshState = ref.read(registerProvider);
                              if (success) {
                                final role = freshState.selectedRole.toLowerCase();
                                String kycStatus = 'unverified';
                                int onboardingStep = 0;
                                bool onboardingCompleted = false;

                                try {
                                  final response = await ApiClient().dio.get(ApiConstants.me);
                                  if (response.statusCode == 200) {
                                    final meData = response.data['data'];
                                    kycStatus = meData['kyc_status'] ?? 'unverified';
                                    final profile = meData['profile'];
                                    if (profile != null) {
                                      onboardingStep = (profile['onboarding_step'] as num?)?.toInt() ?? 0;
                                      onboardingCompleted = profile['onboarding_completed'] == true;
                                    }
                                  }
                                } catch (_) {}

                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).clearSnackBars();

                                if (kycStatus == 'reviewing' || kycStatus == 'in_review' || kycStatus == 'rejected') {
                                  AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.accountStatus, (r) => false);
                                } else if (kycStatus == 'suspended') {
                                  AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.accountSuspended, (r) => false);
                                } else if (kycStatus == 'verified' || kycStatus == 'approved') {
                                  if (role == 'vendor') {
                                    AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.vendorHome, (r) => false);
                                  } else if (role == 'landlord' || role == 'property_manager') {
                                    final storage = const FlutterSecureStorage();
                                    final hasPaidStr = await storage.read(key: 'has_paid_setup');
                                    if (!context.mounted) return;
                                    if (hasPaidStr == 'true') {
                                      AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.landlordHome, (r) => false);
                                    } else {
                                      AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.landlordPayment, (r) => false);
                                    }
                                  } else {
                                    AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (r) => false);
                                  }
                                } else {
                                  if (role == 'landlord' || role == 'property_manager') {
                                    AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.landlordOnboarding, (r) => false);
                                  } else if (role == 'vendor') {
                                    AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.vendorOnboarding, (r) => false);
                                  } else if (role == 'tenant') {
                                    if (!onboardingCompleted && onboardingStep < 5) {
                                      AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.basicProfile, (r) => false);
                                    } else {
                                      AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.accountStatus, (r) => false);
                                    }
                                  } else {
                                    AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (r) => false);
                                  }
                                }
                              } else {
                                ScaffoldMessenger.of(context).clearSnackBars();
                                final errMsg = freshState.errorMessage ?? 'Sign in failed';
                                if (errMsg.toLowerCase().contains('suspended')) {
                                  AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.accountSuspended, (r) => false);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(errMsg),
                                      backgroundColor: Colors.redAccent,
                                    ),
                                  );
                                }
                              }
                            },
                          );
                        },
                      ),

                      SizedBox(height: h * 0.025),

                      // Don't have an account? Sign Up
                      Center(
                        child: GestureDetector(
                          onTap: () => AppNavigator.pushReplacementNamed(context, AppRoutes.register),
                          child: RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: w * 0.034,
                                color: AppColors.textSecondary,
                              ),
                              children: [
                                const TextSpan(text: "Don't have an account? "),
                                TextSpan(
                                  text: 'Sign Up',
                                  style: TextStyle(
                                    color: AppColors.secondary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: w * 0.034,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: h * 0.02),

                      // Explore as Guest
                      Consumer(
                        builder: (context, ref, _) {
                          final role = ref.watch(registerProvider.select((s) => s.selectedRole)).toLowerCase();
                          if (role != 'tenant') return const SizedBox.shrink();

                          return Center(
                            child: TextButton(
                              onPressed: () => AppNavigator.toTenantHome(context),
                              child: Text(
                                'Explore Properties as Guest',
                                style: TextStyle(
                                  fontSize: w * 0.035,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
