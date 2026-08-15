import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';

// ── Auth ─────────────────────────────────────────────────────────────────────
import 'package:tenant_and_landlord_application/screens/auth/welcome_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/verification_success_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/verification_rejected_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/account_status_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/account_suspended_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/register_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/login_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/otp_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/support_chat_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/forgot_password_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/verify_otp_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/reset_password_screen.dart';
import 'package:tenant_and_landlord_application/screens/auth/role_selection_screen.dart';

// ── Onboarding ───────────────────────────────────────────────────────────────
import 'package:tenant_and_landlord_application/screens/basic_profile_screen.dart';
import 'package:tenant_and_landlord_application/screens/employment_screen.dart';
import 'package:tenant_and_landlord_application/screens/preferences_screen.dart';

// ── Main Shell (Bottom Nav) ───────────────────────────────────────────────────
import 'package:tenant_and_landlord_application/screens/tenant_shell.dart';

// ── Standalone Tenant Screens ────────────────────────────────────────────────
import 'package:tenant_and_landlord_application/screens/home_dashboard_screen.dart';
import 'package:tenant_and_landlord_application/screens/property_details_screen.dart';
import 'package:tenant_and_landlord_application/screens/filter_screen.dart';
import 'package:tenant_and_landlord_application/screens/notification_screen.dart';
import 'package:tenant_and_landlord_application/screens/chat_list_screen.dart';
import 'package:tenant_and_landlord_application/screens/chat_details_screen.dart';
import 'package:tenant_and_landlord_application/screens/profile_screen.dart';
import 'package:tenant_and_landlord_application/screens/payment_history_screen.dart';
import 'package:tenant_and_landlord_application/screens/pay_rent_screen.dart';
import 'package:tenant_and_landlord_application/screens/lease_summary_screen.dart';
import 'package:tenant_and_landlord_application/screens/request_tracking_screen.dart';
import 'package:tenant_and_landlord_application/screens/maintenance_request_screen.dart';
import 'package:tenant_and_landlord_application/screens/application_checkout_screen.dart';
import 'package:tenant_and_landlord_application/screens/tenant_applications_screen.dart';
import 'package:tenant_and_landlord_application/screens/tenant_kyc_upload_screen.dart';
import 'package:tenant_and_landlord_application/screens/tenant_screening_apply_screen.dart';

// ── Tenant Dedicated Portal ──────────────────────────────────────────────────
import 'package:tenant_and_landlord_application/screens/tenant/tenant_dashboard_screen.dart';
import 'package:tenant_and_landlord_application/screens/tenant/tenant_pay_rent_screen.dart';
import 'package:tenant_and_landlord_application/screens/tenant/tenant_create_ticket_screen.dart';
import 'package:tenant_and_landlord_application/screens/tenant/tenant_lease_screen.dart';
import 'package:tenant_and_landlord_application/screens/tenant/tenant_saved_properties_screen.dart';
import 'package:tenant_and_landlord_application/screens/tenant/tenant_browse_properties_screen.dart';

// ── Landlord Portal ──────────────────────────────────────────────────────────
import 'package:tenant_and_landlord_application/screens/landlord/landlord_shell.dart';
import 'package:tenant_and_landlord_application/screens/landlord/property_details_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/tenant_details_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/create_work_order_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/work_order_details_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/post_job_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/bids_received_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/confirm_assignment_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/job_chat_room_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/lease_management_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/financial_overview_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/landlord_onboarding_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/ai_smart_assistant_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/add_property_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/edit_property_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/lease_detail_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/landlord_applications_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/landlord_profile_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/landlord_payout_settings_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/landlord_chatbot_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/screening_detail_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/move_in_checklists_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/move_out_inspections_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/invoices_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/landlord_payment_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/billing_subscription_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/vendor_directory_screen.dart';
import 'package:tenant_and_landlord_application/screens/landlord/calendar_screen.dart';

// ── Vendor Portal ────────────────────────────────────────────────────────────
import 'package:tenant_and_landlord_application/screens/vendor/vendor_onboarding_screen.dart';
import 'package:tenant_and_landlord_application/screens/vendor/vendor_shell.dart';
import 'package:tenant_and_landlord_application/screens/vendor/vendor_work_order_details_screen.dart';
import 'package:tenant_and_landlord_application/screens/vendor/vendor_gps_checkin_screen.dart';
import 'package:tenant_and_landlord_application/screens/vendor/vendor_performance_screen.dart';
import 'package:tenant_and_landlord_application/screens/vendor/vendor_job_details_screen.dart';
import 'package:tenant_and_landlord_application/screens/vendor/vendor_submit_bid_screen.dart';

class AppRouter {
  AppRouter._();

  static Map<String, WidgetBuilder> get routes => {
        // ── Auth & Entry ─────────────────────────────────────────────────────
        AppRoutes.root: (_) => const RoleSelectionScreen(),
        AppRoutes.welcome: (_) => const WelcomeScreen(),
        AppRoutes.register: (_) => const RegisterScreen(),
        AppRoutes.login: (_) => const LoginScreen(),
        AppRoutes.otp: (_) => const OtpScreen(),
        AppRoutes.roleSelection: (_) => const RoleSelectionScreen(),
        AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
        AppRoutes.verifyOtp: (_) => const VerifyOtpScreen(),
        AppRoutes.resetPassword: (_) => const ResetPasswordScreen(),
        AppRoutes.verificationSuccess: (_) => const VerificationSuccessScreen(),
        AppRoutes.verificationRejected: (_) => const VerificationRejectedScreen(),
        AppRoutes.accountStatus: (_) => const AccountStatusScreen(),
        AppRoutes.accountSuspended: (_) => const AccountSuspendedScreen(),
        AppRoutes.supportChat: (_) => const SupportChatScreen(),

        // ── Onboarding ───────────────────────────────────────────────────────
        AppRoutes.basicProfile: (_) => const BasicProfileScreen(),
        AppRoutes.employment: (_) => const EmploymentScreen(),
        AppRoutes.preferences: (_) => const PreferencesScreen(),

        // ── Tenant Shell ─────────────────────────────────────────────────────
        AppRoutes.home: (_) => const TenantShell(initialIndex: 0),
        AppRoutes.search: (_) => const TenantShell(initialIndex: 1),
        AppRoutes.payments: (_) => const TenantShell(initialIndex: 2),
        AppRoutes.chat: (_) => const TenantShell(initialIndex: 3),
        AppRoutes.profile: (_) => const TenantShell(initialIndex: 4),

        // ── Tenant Portal Dedicated ──────────────────────────────────────────
        AppRoutes.tenantDashboard: (_) => const TenantDashboardScreen(),
        AppRoutes.tenantPayRent: (_) => const TenantPayRentScreen(),
        AppRoutes.tenantCreateTicket: (_) => const TenantCreateTicketScreen(),
        AppRoutes.tenantLease: (_) => const TenantLeaseScreen(),
        AppRoutes.tenantSavedProperties: (_) => const TenantSavedPropertiesScreen(),
        AppRoutes.tenantBrowseProperties: (_) => const TenantBrowsePropertiesScreen(),

        // ── Landlord Portal ──────────────────────────────────────────────────
        AppRoutes.landlordOnboarding: (_) => const LandlordOnboardingScreen(),
        AppRoutes.landlordPendingApproval: (_) => const AccountStatusScreen(),
        AppRoutes.landlordHome: (_) => const LandlordShell(initialIndex: 0),
        AppRoutes.landlordProperties: (_) => const LandlordShell(initialIndex: 1),
        AppRoutes.landlordTenants: (_) => const LandlordShell(initialIndex: 2),
        AppRoutes.landlordMaintenance: (_) => const LandlordShell(initialIndex: 3),
        AppRoutes.landlordPropertyDetails: (_) => const LandlordPropertyDetailsScreen(),
        AppRoutes.landlordTenantDetails: (_) => const LandlordTenantDetailsScreen(),
        AppRoutes.landlordCreateWorkOrder: (_) => const CreateWorkOrderScreen(),
        AppRoutes.landlordWorkOrderDetails: (_) => const WorkOrderDetailsScreen(),
        AppRoutes.landlordPostJob: (_) => const PostJobScreen(),
        AppRoutes.landlordBidsReceived: (_) => const BidsReceivedScreen(),
        AppRoutes.landlordConfirmAssignment: (_) => const ConfirmAssignmentScreen(),
        AppRoutes.landlordJobChat: (_) => const JobChatRoomScreen(),
        AppRoutes.landlordLeaseManagement: (_) => const LeaseManagementScreen(),
        AppRoutes.landlordFinancialOverview: (_) => const FinancialOverviewScreen(),
        AppRoutes.landlordProfile: (_) => const LandlordProfileScreen(),
        AppRoutes.landlordAiAssistant: (_) => const AISmartAssistantScreen(),
        AppRoutes.landlordAddProperty: (_) => const AddPropertyScreen(),
        AppRoutes.landlordEditProperty: (_) => const EditPropertyScreen(),
        AppRoutes.landlordLeaseDetail: (_) => const LandlordLeaseDetailScreen(),
        AppRoutes.landlordApplications: (_) => const LandlordApplicationsScreen(),
        AppRoutes.landlordScreeningDetail: (_) => const ScreeningDetailScreen(),
        AppRoutes.landlordPayoutSettings: (_) => const LandlordPayoutSettingsScreen(),
        AppRoutes.landlordChatbot: (_) => const LandlordChatbotScreen(),
        AppRoutes.landlordMoveInChecklists: (_) => const MoveInChecklistsScreen(),
        AppRoutes.landlordMoveOutInspections: (_) => const MoveOutInspectionsScreen(),
        AppRoutes.landlordInvoices: (_) => const LandlordInvoicesScreen(),
        AppRoutes.landlordPayment: (_) => const LandlordPaymentScreen(),
        AppRoutes.landlordBilling: (_) => const BillingSubscriptionScreen(),
        AppRoutes.landlordVendorDirectory: (_) => const LandlordVendorDirectoryScreen(),
        AppRoutes.landlordCalendar: (_) => const LandlordCalendarScreen(),

        // ── Vendor Portal ────────────────────────────────────────────────────
        AppRoutes.vendorOnboarding: (_) => const VendorOnboardingScreen(),
        AppRoutes.vendorHome: (_) => const VendorShell(initialIndex: 0),
        AppRoutes.vendorWorkOrderDetails: (_) => const VendorWorkOrderDetailsScreen(),
        AppRoutes.vendorGpsCheckin: (_) => const VendorGpsCheckinScreen(),
        AppRoutes.vendorPerformance: (_) => const VendorPerformanceScreen(),
        AppRoutes.vendorJobDetails: (_) => const VendorJobDetailsScreen(),
        AppRoutes.vendorSubmitBid: (_) => const VendorSubmitBidScreen(),

        // ── Standalone Pushed Screens ────────────────────────────────────────
        AppRoutes.propertyDetails: (_) => const PropertyDetailsScreen(),
        AppRoutes.filter: (_) => const FilterScreen(),
        AppRoutes.notifications: (_) => const NotificationsScreen(),
        AppRoutes.chatDetail: (_) => const ChatDetailScreen(),
        AppRoutes.paymentHistory: (_) => const PaymentHistoryScreen(),
        AppRoutes.payRent: (_) => const PayRentScreen(),
        AppRoutes.leaseSummary: (_) => const LeaseSummaryScreen(),
        AppRoutes.requestTracking: (_) => const RequestTrackingScreen(),
        AppRoutes.maintenanceRequest: (_) => const MaintenanceRequestScreen(),
        AppRoutes.applicationCheckout: (_) => const ApplicationCheckoutScreen(),
        AppRoutes.tenantApplications: (_) => const TenantApplicationsScreen(),
        AppRoutes.myApplications: (_) => const TenantApplicationsScreen(),
        AppRoutes.tenantKycUpload: (_) => const TenantKycUploadScreen(),
        AppRoutes.tenantScreeningApply: (_) => const TenantScreeningApplyScreen(),

        // ── Legacy Aliases ───────────────────────────────────────────────────
        AppRoutes.homeDashboard: (_) => const HomeDashboardScreen(),
        AppRoutes.profileScreen: (_) => const ProfileScreen(),
        AppRoutes.chatList: (_) => const ChatListScreen(),
      };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final builder = routes[settings.name];
    if (builder != null) {
      return MaterialPageRoute(
        builder: builder,
        settings: settings,
      );
    }
    return null;
  }
}
