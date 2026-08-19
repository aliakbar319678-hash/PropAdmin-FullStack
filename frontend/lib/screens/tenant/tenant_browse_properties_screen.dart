import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/core/socket_service.dart';

class TenantBrowsePropertiesScreen extends ConsumerStatefulWidget {
  const TenantBrowsePropertiesScreen({super.key});

  @override
  ConsumerState<TenantBrowsePropertiesScreen> createState() => _TenantBrowsePropertiesScreenState();
}

class _TenantBrowsePropertiesScreenState extends ConsumerState<TenantBrowsePropertiesScreen> {
  List<Map<String, dynamic>> _properties = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProperties();
    // Listen for property status changes globally (broadcasted by admin)
    SocketService().on('property_feed_updated', _onSocketUpdate);
  }

  void _onSocketUpdate(dynamic data) {
    if (mounted) {
      _loadProperties();
    }
  }

  @override
  void dispose() {
    final socket = SocketService().socket;
    if (socket != null) {
      socket.off('property_feed_updated', _onSocketUpdate);
    }
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProperties() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final resp = await ApiClient().dio.get(ApiConstants.propertySearch, queryParameters: {'page': 1, 'limit': 100});
      final raw = resp.data['data'];
      final List<dynamic> list = raw is List ? raw : [];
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
          _error = 'Something went wrong. Pull down to refresh.';
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return _properties;
    final q = _searchQuery.toLowerCase();
    return _properties.where((p) {
      final name = (p['name'] ?? p['title'] ?? '').toString().toLowerCase();
      final city = (p['city'] ?? '').toString().toLowerCase();
      final addr = (p['address_line1'] ?? p['location'] ?? '').toString().toLowerCase();
      return name.contains(q) || city.contains(q) || addr.contains(q);
    }).toList();
  }

  String _img(Map<String, dynamic> p) {
    final imgs = p['images'];
    if (imgs is List && imgs.isNotEmpty) {
      final first = imgs[0];
      String url = '';
      if (first is Map) {
        url = first['url']?.toString() ?? '';
      } else {
        url = first.toString();
      }
      if (url.isNotEmpty) {
        if (url.contains('/uploads/')) {
          final path = url.substring(url.indexOf('/uploads/'));
          final base = ApiConstants.baseUrl.replaceAll('/api/v1', '').replaceAll(RegExp(r'/$'), '');
          url = '$base$path';
        } else if (!url.startsWith('http')) {
          final base = ApiConstants.baseUrl.replaceAll('/api/v1', '').replaceAll(RegExp(r'/$'), '');
          final path = url.startsWith('/') ? url : '/$url';
          url = '$base$path';
        }
      }
      return url;
    }
    return '';
  }

  String _price(Map<String, dynamic> p) {
    final rent = p['rent_amount'] ?? p['monthly_rent'] ?? p['price'];
    if (rent != null) {
      final d = double.tryParse(rent.toString()) ?? 0;
      if (d > 0) return '\$${d.toStringAsFixed(0)}/mo';
    }
    return 'Price on request';
  }

  String _location(Map<String, dynamic> p) {
    final parts = [
      p['address_line1']?.toString() ?? '',
      p['city']?.toString() ?? '',
      p['state_province']?.toString() ?? ''
    ].where((s) => s.isNotEmpty).toList();
    return parts.isNotEmpty ? parts.join(', ') : (p['location']?.toString() ?? 'Location unavailable');
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final w = mediaQuery.size.width;
    final bottomPadding = mediaQuery.padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Browse Properties'),
        backgroundColor: AppColors.white,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        centerTitle: false,
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.white,
            padding: EdgeInsets.fromLTRB(w * 0.04, 0, w * 0.04, 12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search by name, city or address…',
                hintStyle: TextStyle(color: AppColors.textHint, fontSize: w * 0.034),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, color: AppColors.textHint),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.inputBg,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _buildError(w)
                    : _filtered.isEmpty
                        ? _buildEmpty(w)
                        : RefreshIndicator(
                            onRefresh: _loadProperties,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(w * 0.04, 12, w * 0.04, bottomPadding + 24),
                              itemCount: _filtered.length,
                              itemBuilder: (ctx, i) => _PropertyCard(
                                property: _filtered[i],
                                imgUrl: _img(_filtered[i]),
                                price: _price(_filtered[i]),
                                location: _location(_filtered[i]),
                                w: w,
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(double w) => Center(
        child: Padding(
          padding: EdgeInsets.all(w * 0.08),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wifi_off_rounded, size: w * 0.16, color: AppColors.textHint),
              SizedBox(height: w * 0.04),
              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: w * 0.035)),
              SizedBox(height: w * 0.05),
              ElevatedButton.icon(
                onPressed: _loadProperties,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              )
            ],
          ),
        ),
      );

  Widget _buildEmpty(double w) => Center(
        child: Padding(
          padding: EdgeInsets.all(w * 0.08),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.home_work_outlined, size: w * 0.16, color: AppColors.textHint),
              SizedBox(height: w * 0.04),
              Text('No approved properties found.', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary, fontSize: w * 0.04)),
              SizedBox(height: w * 0.02),
              Text('Properties will appear here once approved.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: w * 0.032)),
              SizedBox(height: w * 0.05),
              ElevatedButton.icon(
                onPressed: _loadProperties,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              )
            ],
          ),
        ),
      );
}

class _PropertyCard extends StatelessWidget {
  final Map<String, dynamic> property;
  final String imgUrl, price, location;
  final double w;

  const _PropertyCard({
    required this.property,
    required this.imgUrl,
    required this.price,
    required this.location,
    required this.w,
  });

  @override
  Widget build(BuildContext context) {
    final name = property['name']?.toString() ?? property['title']?.toString() ?? 'Property';
    final type = property['type']?.toString() ?? 'apartment';
    final beds = property['bedrooms']?.toString() ?? '';
    final baths = property['bathrooms']?.toString() ?? '';

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, AppRoutes.propertyDetails, arguments: property),
      child: Container(
        margin: EdgeInsets.only(bottom: w * 0.04),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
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
                        ? Image.network(imgUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => _placeholder())
                        : _placeholder(),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      type.isNotEmpty ? (type[0].toUpperCase() + type.substring(1)) : 'Apartment',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: GestureDetector(
                    onTap: () => _saveProperty(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.favorite_border_rounded, color: AppColors.error, size: 20),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.all(w * 0.035),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(fontSize: w * 0.042, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: w * 0.01),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded, size: w * 0.035, color: AppColors.textSecondary),
                      const SizedBox(width: 3),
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
                        price,
                        style: TextStyle(fontSize: w * 0.045, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const Spacer(),
                      if (beds.isNotEmpty && beds != '0') _chip(Icons.bed_rounded, '$beds bd'),
                      if (baths.isNotEmpty && baths != '0') ...[
                        const SizedBox(width: 8),
                        _chip(Icons.bathtub_rounded, '$baths ba'),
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

  Widget _placeholder() => Container(
        color: AppColors.inputBg,
        child: Center(
          child: Icon(Icons.apartment_rounded, color: AppColors.textHint, size: w * 0.12),
        ),
      );

  Widget _chip(IconData icon, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: w * 0.035, color: AppColors.textSecondary),
          const SizedBox(width: 3),
          Text(label, style: TextStyle(fontSize: w * 0.028, color: AppColors.textSecondary)),
        ],
      );

  Future<void> _saveProperty(BuildContext context) async {
    try {
      final id = property['id']?.toString() ?? '';
      if (id.isEmpty) return;
      final resp = await ApiClient().dio.post('${ApiConstants.properties}/$id/save');
      final msg = resp.data?['data']?['message'] ?? 'Saved status updated!';
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: const Color(0xFF27AE60),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update saved status.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}
