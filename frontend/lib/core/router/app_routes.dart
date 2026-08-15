class AppRoutes {
  AppRoutes._();

  // ── Auth & Entry ───────────────────────────────────────────────────────────
  static const String root = '/';
  static const String welcome = '/welcome';
  static const String register = '/register';
  static const String login = '/login';
  static const String otp = '/otp';
  static const String roleSelection = '/role_selection';
  static const String forgotPassword = '/forgot_password';
  static const String verifyOtp = '/verify_otp';
  static const String resetPassword = '/reset_password';
  static const String verificationSuccess = '/verification_success';
  static const String verificationRejected = '/verification_rejected';
  static const String accountStatus = '/account_status';
  static const String accountSuspended = '/account_suspended';
  static const String supportChat = '/support_chat';

  // ── Onboarding ─────────────────────────────────────────────────────────────
  static const String basicProfile = '/basic_profile';
  static const String employment = '/employment';
  static const String preferences = '/preferences';

  // ── Tenant Shell & Standalone ──────────────────────────────────────────────
  static const String home = '/home';
  static const String search = '/search';
  static const String payments = '/payments';
  static const String chat = '/chat';
  static const String profile = '/profile';
  static const String propertyDetails = '/property_details';
  static const String filter = '/filter';
  static const String notifications = '/notifications';
  static const String chatDetail = '/chat/detail';
  static const String paymentHistory = '/payment_history';
  static const String payRent = '/pay_rent';
  static const String leaseSummary = '/lease_summary';
  static const String requestTracking = '/request_tracking';
  static const String maintenanceRequest = '/maintenance_request';
  static const String applicationCheckout = '/application_checkout';
  static const String tenantApplications = '/tenant_applications';
  static const String myApplications = '/my-applications';
  static const String tenantKycUpload = '/tenant_kyc_upload';
  static const String tenantScreeningApply = '/tenant_screening_apply';

  // ── Tenant Portal Dedicated ────────────────────────────────────────────────
  static const String tenantDashboard = '/tenant_dashboard';
  static const String tenantPayRent = '/tenant_pay_rent';
  static const String tenantCreateTicket = '/tenant_create_ticket';
  static const String tenantLease = '/tenant_lease';
  static const String tenantSavedProperties = '/tenant_saved_properties';
  static const String tenantBrowseProperties = '/tenant_browse_properties';

  // ── Landlord Portal ────────────────────────────────────────────────────────
  static const String landlordOnboarding = '/landlord_onboarding';
  static const String landlordPendingApproval = '/landlord_pending_approval';
  static const String landlordHome = '/landlord_home';
  static const String landlordProperties = '/landlord_properties';
  static const String landlordTenants = '/landlord_tenants';
  static const String landlordMaintenance = '/landlord_maintenance';
  static const String landlordPropertyDetails = '/landlord_property_details';
  static const String landlordTenantDetails = '/landlord_tenant_details';
  static const String landlordCreateWorkOrder = '/landlord_create_work_order';
  static const String landlordWorkOrderDetails = '/landlord_work_order_details';
  static const String landlordPostJob = '/landlord_post_job';
  static const String landlordBidsReceived = '/landlord_bids_received';
  static const String landlordConfirmAssignment = '/landlord_confirm_assignment';
  static const String landlordJobChat = '/landlord_job_chat';
  static const String landlordLeaseManagement = '/landlord_lease_management';
  static const String landlordFinancialOverview = '/landlord_financial_overview';
  static const String landlordProfile = '/landlord_profile';
  static const String landlordAiAssistant = '/landlord_ai_assistant';
  static const String landlordAddProperty = '/landlord_add_property';
  static const String landlordEditProperty = '/landlord_edit_property';
  static const String landlordLeaseDetail = '/landlord_lease_detail';
  static const String landlordApplications = '/landlord_applications';
  static const String landlordScreeningDetail = '/landlord_screening_detail';
  static const String landlordPayoutSettings = '/landlord_payout_settings';
  static const String landlordChatbot = '/landlord_chatbot';
  static const String landlordMoveInChecklists = '/landlord_move_in_checklists';
  static const String landlordMoveOutInspections = '/landlord_move_out_inspections';
  static const String landlordInvoices = '/landlord_invoices';
  static const String landlordPayment = '/landlord_payment';
  static const String landlordBilling = '/landlord_billing';
  static const String landlordVendorDirectory = '/landlord_vendor_directory';
  static const String landlordCalendar = '/landlord_calendar';

  // ── Vendor Portal ──────────────────────────────────────────────────────────
  static const String vendorOnboarding = '/vendor_onboarding';
  static const String vendorHome = '/vendor_home';
  static const String vendorWorkOrderDetails = '/vendor_work_order_details';
  static const String vendorGpsCheckin = '/vendor_gps_checkin';
  static const String vendorPerformance = '/vendor_performance';
  static const String vendorJobDetails = '/vendor_job_details';
  static const String vendorSubmitBid = '/vendor_submit_bid';

  // ── Legacy Aliases ─────────────────────────────────────────────────────────
  static const String homeDashboard = '/home_dashboard';
  static const String profileScreen = '/profile_screen';
  static const String chatList = '/chat_list';
}
