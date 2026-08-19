import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';

class TenantSavedPropertiesScreen extends ConsumerStatefulWidget {
  const TenantSavedPropertiesScreen({super.key});

  @override
  ConsumerState<TenantSavedPropertiesScreen> createState() => _TenantSavedPropertiesScreenState();
}

class _TenantSavedPropertiesScreenState extends ConsumerState<TenantSavedPropertiesScreen> {
  List<Map<String, dynamic>> _properties = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    setState(() => _isLoading = true);
    try {
      final resp = await ApiClient().dio.get(ApiConstants.savedProperties);
      final raw = resp.data['data'];
      final List<dynamic> list = raw is List ? raw : [];
      if (mounted) {
        setState(() {
          _properties = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _removeProperty(Map<String, dynamic> property) async {
    final id = property['id']?.toString() ?? '';
    if (id.isEmpty) return;

    // Optimistically remove from UI
    setState(() {
      _properties.removeWhere((p) => p['id']?.toString() == id);
    });

    try {
      await ApiClient().dio.delete('${ApiConstants.properties}/$id/save');
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Property removed from saved homes.'),
            backgroundColor: AppColors.textPrimary,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      // Rollback on failure
      if (mounted) {
        _loadSaved();
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to remove property. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final w = mediaQuery.size.width;
    final bottomPadding = mediaQuery.padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Saved Homes'),
        backgroundColor: AppColors.white,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        centerTitle: false,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _properties.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: w * 0.08),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.favorite_border_rounded, size: w * 0.16, color: AppColors.textHint),
                          SizedBox(height: w * 0.04),
                          Text(
                            'No Saved Homes Yet',
                            style: TextStyle(fontSize: w * 0.045, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          ),
                          SizedBox(height: w * 0.02),
                          Text(
                            'Explore available properties and tap the heart icon to save them for later.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: w * 0.034, color: AppColors.textSecondary, height: 1.4),
                          ),
                          SizedBox(height: w * 0.06),
                          ElevatedButton.icon(
                            onPressed: () => Navigator.pushNamed(context, AppRoutes.tenantBrowseProperties),
                            icon: const Icon(Icons.explore_rounded, size: 18),
                            label: const Text('Browse Properties'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.white,
                              padding: EdgeInsets.symmetric(horizontal: w * 0.06, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadSaved,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(w * 0.04, 16, w * 0.04, bottomPadding + 20),
                      itemCount: _properties.length,
                      itemBuilder: (context, index) {
                        return _buildSavedPropertyCard(context, _properties[index], w);
                      },
                    ),
                  ),
      ),
    );
  }

  Widget _buildSavedPropertyCard(BuildContext context, Map<String, dynamic> property, double w) {
    final name = property['name']?.toString() ?? property['title']?.toString() ?? 'Property';
    final rentRaw = property['rent_amount'] ?? property['monthly_rent'] ?? property['price'];
    final rentNum = double.tryParse(rentRaw?.toString() ?? '0') ?? 0;
    final formattedRent = rentNum > 0 ? '\$${rentNum.toStringAsFixed(0)} / mo' : 'Price on request';
    final location = property['location']?.toString() ?? property['address_line1']?.toString() ?? 'Location unavailable';
    final beds = property['bedrooms']?.toString() ?? '0';
    final baths = property['bathrooms']?.toString() ?? '0';

    final String imgUrl = ApiConstants.getImageUrl(property['images']);

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, AppRoutes.propertyDetails, arguments: property),
      child: Container(
        margin: EdgeInsets.only(bottom: w * 0.04),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
                  child: SizedBox(
                    height: w * 0.45,
                    width: double.infinity,
                    child: imgUrl.isNotEmpty
                        ? Image.network(imgUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => _placeholder(w))
                        : _placeholder(w),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: () => _removeProperty(property),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.favorite, color: AppColors.error, size: 20),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.all(w * 0.04),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: w * 0.042,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      TextButton(
                        onPressed: () => _removeProperty(property),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text('Remove', style: TextStyle(color: AppColors.error, fontSize: w * 0.034, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  SizedBox(height: w * 0.01),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded, size: w * 0.035, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          location,
                          style: TextStyle(fontSize: w * 0.03, color: AppColors.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: w * 0.025),
                  Row(
                    children: [
                      Text(
                        formattedRent,
                        style: TextStyle(
                          fontSize: w * 0.042,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const Spacer(),
                      if (beds != '0')
                        Row(
                          children: [
                            Icon(Icons.bed_rounded, size: w * 0.035, color: AppColors.textSecondary),
                            const SizedBox(width: 3),
                            Text('$beds bd', style: TextStyle(fontSize: w * 0.028, color: AppColors.textSecondary)),
                          ],
                        ),
                      if (baths != '0') ...[
                        const SizedBox(width: 8),
                        Row(
                          children: [
                            Icon(Icons.bathtub_rounded, size: w * 0.035, color: AppColors.textSecondary),
                            const SizedBox(width: 3),
                            Text('$baths ba', style: TextStyle(fontSize: w * 0.028, color: AppColors.textSecondary)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(double w) => Container(
        color: AppColors.inputBg,
        child: Center(
          child: Icon(Icons.apartment_rounded, color: AppColors.textHint, size: w * 0.12),
        ),
      );
}
