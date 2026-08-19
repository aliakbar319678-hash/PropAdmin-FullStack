import 'dart:convert';

class ApiConstants {
  // ── Base URL ────────────────────────────────────────────────────────────────
  static const String baseUrl = 'http://192.168.1.37:5000/api/v1';
  static const String socketUrl = 'http://192.168.1.37:5000';

  static String getImageUrl(dynamic imgs) {
    if (imgs == null) return '';
    if (imgs is String) {
      try {
        imgs = jsonDecode(imgs);
      } catch (_) {}
    }
    if (imgs is List && imgs.isNotEmpty) {
      final first = imgs[0];
      String url = first is Map ? (first['url']?.toString() ?? '') : first.toString();
      if (url.startsWith('http://localhost')) {
         url = url.replaceAll(RegExp(r'http://localhost:\d+'), baseUrl.replaceAll('/api/v1', ''));
      }
      if (url.isNotEmpty && !url.startsWith('http')) {
        final base = baseUrl.replaceAll('/api/v1', '').replaceAll(RegExp(r'/$'), '');
        url = '$base${url.startsWith('/') ? url : '/$url'}';
      }
      return url;
    }
    return '';
  }

  // ── Auth ────────────────────────────────────────────────────────────────────
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String refresh = '/auth/refresh';
  static const String me = '/auth/me';
  static const String verifyOtp = '/auth/verify-otp';
  static const String resendOtp = '/auth/resend-otp';

  // ── Users / Profile ─────────────────────────────────────────────────────────
  static const String userProfile = '/auth/me';
  static const String usersTenants = '/users/tenants';
  static const String updateProfile = '/users/me/profile';
  static const String onboardingStep = '/users/me/onboarding';
  static const String userOnboarding = '/users/me/onboarding';

  // ── Properties ──────────────────────────────────────────────────────────────
  static const String properties = '/properties';
  static const String propertySearch = '/properties/search';
  static const String savedProperties = '/properties/saved/me';

  // ── Applications ────────────────────────────────────────────────────────────
  static const String applications = '/applications';
  static const String applicationDraft = '/applications/draft';
  static const String applicationsMe = '/applications/me';
  static String applicationSubmit(String id) => '/applications/$id/submit';
  static String applicationScreening(String id) => '/applications/$id/screening';
  static String applicationById(String id) => '/applications/$id';

  // ── Screening ────────────────────────────────────────────────────────────────
  static String screeningApplication(String id) => '/screening/applications/$id';
  static String screeningCreditReport(String id) => '/screening/applications/$id/credit-report';
  static String screeningBackgroundCheck(String id) => '/screening/applications/$id/background-check';
  static String screeningDecision(String id) => '/screening/applications/$id/decision';

  // Dynamic property routes (use with string interpolation)
  // GET/PUT/DELETE /properties/{id}
  // GET/POST       /properties/{id}/units
  // PUT/DELETE     /properties/{id}/units/{unitId}

  // ── Leases ──────────────────────────────────────────────────────────────────
  static const String leases = '/leases';
  static const String leasesDashboard = '/leases/dashboard';
  static const String leasesExpiringSoon = '/leases/expiring-soon';

  // Dynamic lease routes (use with string interpolation)
  // POST /leases/{id}/renew
  // PUT  /leases/{id}/status
  // GET  /leases/{id}

  // ── AI ──────────────────────────────────────────────────────────────────────
  static const String aiChat = '/ai/chat';
  static const String aiLandlordChat = '/ai/landlord-chat';

  // ── Finance ─────────────────────────────────────────────────────────────────
  static const String financeDashboard = '/finance/dashboard';
  static const String initiatePayment = '/finance/payments/initiate';
  static const String vendorEarnings = '/finance/vendor/earnings';
  static const String generateInvoice = '/finance/invoices';
  static const String invoices = '/finance/invoices';
  static const String recordManualPayment = '/finance/invoices/record-manual';
  static const String payoutAccount = '/payouts/landlord/accounts';

  // ── Payments (Stripe) ───────────────────────────────────────────────────────
  static const String stripePublishableKey = 'pk_live_51TiK55JDtDmwxCKIIHWUGWxnBhD6nXcrZK382kkQlH06S16ulqeRXGD4bW9096IVs0PEEBCdmuXmyBs3N3a3cinG00UGb1PLfP';
  static const String paymentSetupIntent = '/payments/setup-intent';
  static const String paymentCards = '/payments/cards';
  static const String paymentCardsDefault = '/payments/cards/default'; // POST
  static String paymentCardDelete(String id) => '/payments/cards/$id';
  static const String paymentCharge = '/payments/charge';
  static const String paymentHistory = '/payments/history';


  // ── Maintenance & Jobs ───────────────────────────────────────────────────────
  static const String workOrders = '/maintenance/work-orders';
  static const String maintenanceBids = '/maintenance/bids';
  static const String vendorJobs = '/maintenance/vendor/jobs';
  static const String jobs = '/jobs';

  // Dynamic maintenance routes
  static String workOrderById(String id) => '/maintenance/work-orders/$id';
  static String workOrderBids(String id) => '/maintenance/work-orders/$id/bids';
  static String bidAccept(String id) => '/maintenance/bids/$id/accept';
  static String workOrderStatus(String id) => '/maintenance/work-orders/$id/status';

  // ── Tenant ───────────────────────────────────────────────────────────────────
  static const String tenantActiveLease = '/tenant/active-lease';

  // ── Vendors ──────────────────────────────────────────────────────────────────
  static const String vendorDirectory = '/vendors/directory';

  // ── Uploads ──────────────────────────────────────────────────────────────────
  static const String uploadsAvatar = '/uploads/avatar';
  static const String uploadsGeneric = '/uploads/generic';
  static String uploadsKycDocument(String docType) => '/uploads/kyc/$docType';
  static String uploadsPropertyImage(String propertyId) =>
      '/uploads/property/$propertyId/image';
  static String uploadsWorkOrderPhoto(String workOrderId) =>
      '/uploads/work-order/$workOrderId/photo';

  // ── Notifications ────────────────────────────────────────────────────────────
  static const String notifications = '/notifications';
  static const String notificationsUnread = '/notifications/unread';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static const String notificationsReadAll = '/notifications/read-all';
  static String notificationRead(String id) => '/notifications/$id/read';

  // ── Chat ─────────────────────────────────────────────────────────────────────
  static const String chatRooms = '/chat/rooms';

  // ── Reports ──────────────────────────────────────────────────────────────────
  static const String reports = '/reports';

  // ── Helper: build property URL ───────────────────────────────────────────────
  static String property(String id) => '/properties/$id';
  static String propertyUnits(String propertyId) =>
      '/properties/$propertyId/units';
  static String propertyUnit(String propertyId, String unitId) =>
      '/properties/$propertyId/units/$unitId';

  // ── Helper: build lease URL ──────────────────────────────────────────────────
  static String leaseById(String id) => '/leases/$id';
  static String leaseRenew(String id) => '/leases/$id/renew';
  static String leaseStatus(String id) => '/leases/$id/status';
  static String leaseInspections(String id) => '/leases/$id/inspections';

  // ── Support Tickets ───────────────────────────────────────────────────────────
  static const String supportTickets = '/tickets';
  static String supportTicketById(String id) => '/tickets/$id';
  static String supportTicketComments(String id) => '/tickets/$id/comments';

}
