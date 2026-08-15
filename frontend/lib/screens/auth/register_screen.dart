import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/core/router/app_navigator.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:tenant_and_landlord_application/provider/auth_provider.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_input_field.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_primary_button.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_phone_input_field.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  bool _isInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final routeName = ModalRoute.of(context)?.settings.name;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          if (routeName == AppRoutes.login) {
            ref.read(registerProvider.notifier).setLoginMode(true);
          } else if (routeName == AppRoutes.register) {
            ref.read(registerProvider.notifier).setLoginMode(false);
          }
        }
      });
      _isInitialized = true;
    }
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
            // ── Top area (dark bg) ────────────────────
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
                      Consumer(
                        builder: (context, ref, _) {
                          final isLogin = ref.watch(registerProvider.select((s) => s.isLogin));
                          return Text(
                            isLogin ? 'Sign In' : 'Create Account',
                            style: TextStyle(
                              fontSize: w * 0.048,
                              fontWeight: FontWeight.w600,
                              color: AppColors.white,
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  SizedBox(height: h * 0.022),

                  Consumer(
                    builder: (context, ref, _) {
                      final isLogin = ref.watch(registerProvider.select((s) => s.isLogin));
                      return Column(
                        children: [
                          Text(
                            isLogin ? 'WELCOME BACK' : 'JOIN T&L',
                            style: TextStyle(
                              fontSize: w * 0.038,
                              fontWeight: FontWeight.w600,
                              color: AppColors.secondary,
                              letterSpacing: 1.5,
                            ),
                          ),
                          SizedBox(height: h * 0.008),
                          Text(
                            isLogin
                                ? 'Sign in to access your properties,\ntenants, and maintenance requests.'
                                : 'Experience the future of property management.\nCreate your account in less than 2 minutes.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: w * 0.033,
                              color: AppColors.white.withValues(alpha: 0.65),
                              height: 1.5,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            // ── Form Area (White Card) ────────────────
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
                  padding: EdgeInsets.symmetric(
                    horizontal: pad,
                    vertical: h * 0.03,
                  ),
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

                      // Full Name (Registration only)
                      Consumer(
                        builder: (context, ref, _) {
                          final isLogin = ref.watch(registerProvider.select((s) => s.isLogin));
                          if (isLogin) return const SizedBox.shrink();

                          final fnError = ref.watch(registerProvider.select((s) => s.fullNameError));
                          final notif = ref.read(registerProvider.notifier);

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Full Name',
                                style: TextStyle(
                                  fontSize: w * 0.034,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TLInputField(
                                hint: 'e.g. John Doe',
                                prefixIcon: Icons.person_outline_rounded,
                                keyboardType: TextInputType.name,
                                errorText: fnError,
                                onChanged: notif.updateFullName,
                              ),
                              SizedBox(height: h * 0.02),
                            ],
                          );
                        },
                      ),

                      // Email Field
                      Consumer(
                        builder: (context, ref, _) {
                          final emailError = ref.watch(registerProvider.select((s) => s.emailError));
                          final notif = ref.read(registerProvider.notifier);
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

                      // Phone Field (Registration only)
                      Consumer(
                        builder: (context, ref, _) {
                          final isLogin = ref.watch(registerProvider.select((s) => s.isLogin));
                          if (isLogin) return const SizedBox.shrink();

                          final phoneError = ref.watch(registerProvider.select((s) => s.phoneError));
                          final notif = ref.read(registerProvider.notifier);

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Phone Number',
                                style: TextStyle(
                                  fontSize: w * 0.034,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TLPhoneInputField(
                                errorText: phoneError,
                                onChanged: (fullPhone) => notif.updatePhone(fullPhone),
                              ),
                            ],
                          );
                        },
                      ),

                      SizedBox(height: h * 0.02),

                      // Password Field
                      Consumer(
                        builder: (context, ref, _) {
                          final passError = ref.watch(registerProvider.select((s) => s.passwordError));
                          final obscure = ref.watch(registerProvider.select((s) => s.obscurePassword));
                          final notif = ref.read(registerProvider.notifier);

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

                      // Agree Terms (Registration only)
                      Consumer(
                        builder: (context, ref, _) {
                          final isLogin = ref.watch(registerProvider.select((s) => s.isLogin));
                          if (isLogin) return const SizedBox.shrink();

                          final agree = ref.watch(registerProvider.select((s) => s.agreeToTerms));
                          final notif = ref.read(registerProvider.notifier);

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: Checkbox(
                                  value: agree,
                                  activeColor: AppColors.primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  onChanged: (v) => notif.toggleTerms(),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'I agree to the Terms of Service & Privacy Policy',
                                  style: TextStyle(
                                    fontSize: w * 0.032,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),

                      SizedBox(height: h * 0.025),

                      // Submit Primary Button
                      Consumer(
                        builder: (context, ref, _) {
                          final isLoading = ref.watch(registerProvider.select((s) => s.isLoading));
                          final isLogin = ref.watch(registerProvider.select((s) => s.isLogin));
                          final notif = ref.read(registerProvider.notifier);

                          return TLPrimaryButton(
                            label: isLogin ? 'Sign In' : 'Create Account',
                            isLoading: isLoading,
                            trailing: const Icon(
                              Icons.arrow_forward_rounded,
                              color: AppColors.white,
                              size: 18,
                            ),
                            onTap: () async {
                              FocusScope.of(context).unfocus();
                              final wasLogin = ref.read(registerProvider).isLogin;
                              final success = await notif.submit();
                              if (!context.mounted) return;

                              final freshState = ref.read(registerProvider);
                              if (success) {
                                ScaffoldMessenger.of(context).clearSnackBars();
                                if (wasLogin) {
                                  if (freshState.selectedRole == 'landlord') {
                                    AppNavigator.toLandlordHome(context);
                                  } else if (freshState.selectedRole == 'vendor') {
                                    AppNavigator.toVendorHome(context);
                                  } else {
                                    AppNavigator.toTenantHome(context);
                                  }
                                } else {
                                  AppNavigator.pushNamedAndRemoveUntil(context, AppRoutes.otp, (r) => false);
                                }
                              } else {
                                ScaffoldMessenger.of(context).clearSnackBars();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(freshState.errorMessage ?? 'Authentication failed'),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                              }
                            },
                          );
                        },
                      ),

                      SizedBox(height: h * 0.025),

                      // Sign In / Sign Up toggle
                      Center(
                        child: GestureDetector(
                          onTap: () => ref.read(registerProvider.notifier).toggleMode(),
                          child: Consumer(
                            builder: (context, ref, _) {
                              final isLogin = ref.watch(registerProvider.select((s) => s.isLogin));
                              return RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: w * 0.034,
                                    color: AppColors.textSecondary,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: isLogin ? "Don't have an account? " : 'Already have an account? ',
                                    ),
                                    TextSpan(
                                      text: isLogin ? 'Sign Up' : 'Sign In',
                                      style: TextStyle(
                                        color: AppColors.secondary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: w * 0.034,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Explore as Guest
                      Consumer(
                        builder: (context, ref, _) {
                          final role = ref.watch(registerProvider.select((s) => s.selectedRole)).toLowerCase();
                          if (role != 'tenant') return const SizedBox.shrink();

                          return Center(
                            child: TextButton(
                              onPressed: () => AppNavigator.toTenantHome(context),
                              child: const Text(
                                'Explore Properties as Guest',
                                style: TextStyle(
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
