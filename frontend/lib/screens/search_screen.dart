import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_user_avatar.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  List<Map<String, dynamic>> _properties = [];
  bool _isLoading = true;
  String? _error;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadProperties();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProperties() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final resp = await ApiClient().dio.get(
        ApiConstants.propertySearch,
        queryParameters: {'page': 1, 'limit': 500},
      );
      final raw = resp.data['data'];
      final list = raw is List ? raw : [];
      if (mounted) {
        setState(() {
          _properties = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _isLoading = false;
        });
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.response?.data?['message']?.toString() ?? 'Failed to load properties.';
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Something went wrong. Pull to refresh.';
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return _properties;
    final q = _searchQuery.toLowerCase();
    return _properties.where((p) {
      final name = (p['name'] ?? '').toString().toLowerCase();
      final city = (p['city'] ?? '').toString().toLowerCase();
      final addr = (p['address_line1'] ?? '').toString().toLowerCase();
      final type = (p['type'] ?? '').toString().toLowerCase();
      return name.contains(q) || city.contains(q) || addr.contains(q) || type.contains(q);
    }).toList();
  }


  String _getPrice(Map<String, dynamic> p) {
    final rent = p['rent_amount'] ?? p['price'];
    if (rent != null) {
      final d = double.tryParse(rent.toString()) ?? 0;
      if (d > 0) return '\$${d.toStringAsFixed(0)}/mo';
    }
    return 'Price on request';
  }

  String _getLocation(Map<String, dynamic> p) {
    final parts = [
      p['address_line1']?.toString() ?? '',
      p['city']?.toString() ?? '',
      p['state_province']?.toString() ?? '',
    ].where((s) => s.isNotEmpty).toList();
    return parts.isNotEmpty ? parts.join(', ') : 'Location unavailable';
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            TLUserAvatar(radius: w * 0.045),
            SizedBox(width: w * 0.03),
            Text(
              'T&L',
              style: TextStyle(
                fontSize: w * 0.05,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.notifications_none_rounded, color: AppColors.primary, size: w * 0.065),
            onPressed: () => Navigator.pushNamed(context, '/notifications'),
          ),
          SizedBox(width: w * 0.02),
        ],
      ),
      body: Column(
        children: [
          // ── Search Bar ──────────────────────────────────────────────────
          Container(
            color: AppColors.white,
            padding: EdgeInsets.fromLTRB(w * 0.04, 0, w * 0.04, w * 0.04),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search by name, city or address…',
                    hintStyle: TextStyle(color: AppColors.textHint, fontSize: w * 0.036),
                    prefixIcon: Icon(Icons.search_rounded, color: AppColors.textHint, size: w * 0.055),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded, color: AppColors.textHint, size: w * 0.05),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.inputBg,
                    contentPadding: EdgeInsets.symmetric(vertical: w * 0.03),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Results Header ──────────────────────────────────────────────
          if (!_isLoading && _error == null)
            Container(
              color: AppColors.scaffoldBg,
              padding: EdgeInsets.symmetric(horizontal: w * 0.05, vertical: w * 0.03),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _searchQuery.isEmpty
                        ? 'All Approved Properties'
                        : 'Results for "$_searchQuery"',
                    style: TextStyle(
                      fontSize: w * 0.038,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: w * 0.03, vertical: w * 0.015),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_filtered.length} found',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: w * 0.032,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // ── Body ───────────────────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _buildError()
                    : _filtered.isEmpty
                        ? _buildEmpty()
                        : RefreshIndicator(
                            onRefresh: _loadProperties,
                            color: AppColors.primary,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(w * 0.04, 0, w * 0.04, w * 0.06),
                              itemCount: _filtered.length,
                              itemBuilder: (ctx, i) {
                                final p = _filtered[i];
                                return _SearchPropertyCard(
                                  property: p,
                                  imageUrl: ApiConstants.getImageUrl(p['images']),
                                  price: _getPrice(p),
                                  location: _getLocation(p),
                                  w: w,
                                  h: h,
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 64, color: AppColors.textHint),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _loadProperties,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              ),
            ],
          ),
        ),
      );

  Widget _buildEmpty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.home_work_outlined, size: 64, color: AppColors.textHint),
              const SizedBox(height: 16),
              Text(
                _searchQuery.isEmpty ? 'No approved properties found.' : 'No results for "$_searchQuery"',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary, fontSize: 16),
              ),
              const SizedBox(height: 8),
              const Text(
                'Properties appear here once admin approves them.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _loadProperties,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              ),
            ],
          ),
        ),
      );
}

// ── Property Card ────────────────────────────────────────────────────────────
class _SearchPropertyCard extends StatefulWidget {
  final Map<String, dynamic> property;
  final String imageUrl, price, location;
  final double w, h;

  const _SearchPropertyCard({
    required this.property,
    required this.imageUrl,
    required this.price,
    required this.location,
    required this.w,
    required this.h,
  });

  @override
  State<_SearchPropertyCard> createState() => _SearchPropertyCardState();
}

class _SearchPropertyCardState extends State<_SearchPropertyCard> {
  bool _isSaving = false;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.property['is_saved'] == true || widget.property['saved'] == true;
  }

  Future<void> _saveProperty() async {
    final id = widget.property['id']?.toString() ?? '';
    if (id.isEmpty) return;
    setState(() => _isSaving = true);
    try {
      await ApiClient().dio.post('${ApiConstants.properties}/$id/save');
      if (mounted) {
        setState(() {
          _isSaved = !_isSaved;
        });
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Property saved! ❤️'), backgroundColor: Color(0xFF27AE60)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save property.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.w;
    final h = widget.h;
    final name = widget.property['name']?.toString() ?? 'Property';
    final type = widget.property['type']?.toString() ?? 'apartment';
    final beds = widget.property['bedrooms']?.toString() ?? '';
    final baths = widget.property['bathrooms']?.toString() ?? '';
    final sqft = widget.property['square_feet']?.toString() ?? '';

    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.propertyDetails,
        arguments: widget.property,
      ),
      child: Container(
        margin: EdgeInsets.only(bottom: h * 0.022),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image ──────────────────────────────────────────────────
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                  child: SizedBox(
                    height: h * 0.22,
                    width: double.infinity,
                    child: widget.imageUrl.isNotEmpty
                        ? Image.network(
                            widget.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _placeholder(w),
                          )
                        : _placeholder(w),
                  ),
                ),
                // Type badge
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: w * 0.03, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      type[0].toUpperCase() + type.substring(1),
                      style: TextStyle(color: Colors.white, fontSize: w * 0.03, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                // Save button
                Positioned(
                  top: 10,
                  right: 10,
                  child: GestureDetector(
                    onTap: _isSaving ? null : _saveProperty,
                    child: Container(
                      padding: EdgeInsets.all(w * 0.022),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: _isSaving
                          ? SizedBox(
                              width: w * 0.04,
                              height: w * 0.04,
                              child: const CircularProgressIndicator(strokeWidth: 2, color: AppColors.error),
                            )
                          : Icon(_isSaved ? Icons.favorite : Icons.favorite_border_rounded, color: _isSaved ? AppColors.error : AppColors.textSecondary, size: w * 0.05),
                    ),
                  ),
                ),
              ],
            ),

            // ── Details ────────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.all(w * 0.04),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name & Price row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: w * 0.042,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: w * 0.02),
                      Text(
                        widget.price,
                        style: TextStyle(
                          fontSize: w * 0.04,
                          fontWeight: FontWeight.w800,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: h * 0.008),
                  // Location
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, color: AppColors.textHint, size: w * 0.038),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.location,
                          style: TextStyle(color: AppColors.textSecondary, fontSize: w * 0.033),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: h * 0.01),
                  // Beds / Baths / Sqft chips
                  Row(
                    children: [
                      if (beds.isNotEmpty) _chip(Icons.bed_rounded, '$beds Bed', w),
                      if (beds.isNotEmpty && baths.isNotEmpty) SizedBox(width: w * 0.02),
                      if (baths.isNotEmpty) _chip(Icons.bathtub_rounded, '$baths Bath', w),
                      if (sqft.isNotEmpty) ...[SizedBox(width: w * 0.02), _chip(Icons.square_foot_rounded, '${sqft}sqft', w)],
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
        child: Center(child: Icon(Icons.apartment_rounded, color: AppColors.textHint, size: w * 0.12)),
      );

  Widget _chip(IconData icon, String label, double w) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: w * 0.035, color: AppColors.textSecondary),
          SizedBox(width: w * 0.01),
          Text(label, style: TextStyle(fontSize: w * 0.03, color: AppColors.textSecondary)),
        ],
      );
}
