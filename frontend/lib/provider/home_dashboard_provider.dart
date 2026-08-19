import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/core/socket_service.dart';

class HomeDashboardState {
  final String selectedFilter;
  final String avatarUrl;
  final String userName;
  final bool isLoadingProfile;
  final List<Map<String, dynamic>> featuredProperties;
  final bool isLoadingProperties;

  const HomeDashboardState({
    this.selectedFilter = 'Price',
    this.avatarUrl = '',
    this.userName = '',
    this.isLoadingProfile = false,
    this.featuredProperties = const [],
    this.isLoadingProperties = false,
  });

  HomeDashboardState copyWith({
    String? selectedFilter,
    String? avatarUrl,
    String? userName,
    bool? isLoadingProfile,
    List<Map<String, dynamic>>? featuredProperties,
    bool? isLoadingProperties,
  }) {
    return HomeDashboardState(
      selectedFilter: selectedFilter ?? this.selectedFilter,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      userName: userName ?? this.userName,
      isLoadingProfile: isLoadingProfile ?? this.isLoadingProfile,
      featuredProperties: featuredProperties ?? this.featuredProperties,
      isLoadingProperties: isLoadingProperties ?? this.isLoadingProperties,
    );
  }
}

class HomeDashboardNotifier extends StateNotifier<HomeDashboardState> {
  HomeDashboardNotifier() : super(const HomeDashboardState()) {
    loadDashboardData();
    _setupSocket();
  }

  void _setupSocket() {
    SocketService().on('property_feed_updated', _onPropertyFeedUpdated);
  }

  void _onPropertyFeedUpdated(dynamic data) {
    loadFeaturedProperties();
  }

  @override
  void dispose() {
    final socket = SocketService().socket;
    if (socket != null) {
      socket.off('property_feed_updated', _onPropertyFeedUpdated);
    }
    super.dispose();
  }

  void selectFilter(String filter) {
    state = state.copyWith(selectedFilter: filter);
  }

  Future<void> loadDashboardData() async {
    await Future.wait([
      loadProfile(),
      loadFeaturedProperties(),
    ]);
  }

  Future<void> loadProfile() async {
    try {
      state = state.copyWith(isLoadingProfile: true);
      final resp = await ApiClient().dio.get(ApiConstants.me);
      if (resp.statusCode == 200) {
        final data = resp.data['data'] as Map<String, dynamic>? ?? {};
        state = state.copyWith(
          avatarUrl: data['avatar_url']?.toString() ?? '',
          userName: data['legal_first_name']?.toString() ?? data['display_name']?.toString() ?? 'User',
          isLoadingProfile: false,
        );
      }
    } catch (e) {
      debugPrint('Failed to load profile for dashboard: $e');
      state = state.copyWith(isLoadingProfile: false);
    }
  }

  Future<void> loadFeaturedProperties() async {
    try {
      state = state.copyWith(isLoadingProperties: true);
      // Use /properties/search so rent_amount (from units) is included in results
      final resp = await ApiClient().dio.get(
        ApiConstants.propertySearch,
        queryParameters: {'page': 1, 'limit': 50},
      );
      if (resp.statusCode == 200) {
        final raw = resp.data['data'];
        final list = (raw is List ? raw : [])
            .map((e) => e as Map<String, dynamic>)
            .toList();
        state = state.copyWith(
          featuredProperties: list,
          isLoadingProperties: false,
        );
      }
    } catch (e) {
      debugPrint('Failed to load featured properties: $e');
      state = state.copyWith(isLoadingProperties: false);
    }
  }
}

final homeDashboardProvider =
    StateNotifierProvider<HomeDashboardNotifier, HomeDashboardState>(
  (ref) => HomeDashboardNotifier(),
);
