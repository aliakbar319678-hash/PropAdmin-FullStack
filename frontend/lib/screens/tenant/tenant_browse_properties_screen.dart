import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';

class TenantBrowsePropertiesScreen extends StatefulWidget {
  const TenantBrowsePropertiesScreen({super.key});
  @override
  State<TenantBrowsePropertiesScreen> createState() => _TenantBrowsePropertiesScreenState();
}

class _TenantBrowsePropertiesScreenState extends State<TenantBrowsePropertiesScreen> {
  List<Map<String, dynamic>> _properties = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _loadProperties(); }
  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _loadProperties() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final resp = await ApiClient().dio.get(ApiConstants.propertySearch, queryParameters: {'page': 1, 'limit': 50});
      final raw = resp.data['data'];
      final List<dynamic> list = raw is List ? raw : [];
      setState(() { _properties = list.map((e) => Map<String, dynamic>.from(e as Map)).toList(); _isLoading = false; });
    } on DioException catch (e) {
      setState(() { _error = e.response?.data?['message']?.toString() ?? 'Failed to load properties.'; _isLoading = false; });
    } catch (_) {
      setState(() { _error = 'Something went wrong. Pull to refresh.'; _isLoading = false; });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return _properties;
    final q = _searchQuery.toLowerCase();
    return _properties.where((p) {
      final name = (p['name'] ?? '').toString().toLowerCase();
      final city = (p['city'] ?? '').toString().toLowerCase();
      final addr = (p['address_line1'] ?? '').toString().toLowerCase();
      return name.contains(q) || city.contains(q) || addr.contains(q);
    }).toList();
  }

  String _img(Map<String, dynamic> p) {
    final imgs = p['images'];
    if (imgs is List && imgs.isNotEmpty) {
      final first = imgs[0];
      if (first is Map) return first['url']?.toString() ?? '';
      return first.toString();
    }
    return '';
  }

  String _price(Map<String, dynamic> p) {
    final rent = p['rent_amount'] ?? p['price'];
    if (rent != null) {
      final d = double.tryParse(rent.toString()) ?? 0;
      if (d > 0) return '\$${d.toStringAsFixed(0)}/mo';
    }
    return 'Price on request';
  }

  String _location(Map<String, dynamic> p) {
    final parts = [p['address_line1']?.toString() ?? '', p['city']?.toString() ?? '', p['state_province']?.toString() ?? ''].where((s) => s.isNotEmpty).toList();
    return parts.isNotEmpty ? parts.join(', ') : 'Location unavailable';
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(title: const Text('Browse Properties'), backgroundColor: AppColors.white, elevation: 0, foregroundColor: AppColors.textPrimary),
      body: Column(children: [
        Container(
          color: AppColors.white,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search by name, city or address…',
              hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 13),
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint),
              suffixIcon: _searchQuery.isNotEmpty ? IconButton(icon: const Icon(Icons.clear_rounded, color: AppColors.textHint), onPressed: () { _searchCtrl.clear(); setState(() => _searchQuery = ''); }) : null,
              filled: true, fillColor: AppColors.inputBg,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null ? _buildError()
            : _filtered.isEmpty ? _buildEmpty()
            : RefreshIndicator(
                onRefresh: _loadProperties,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: _filtered.length,
                  itemBuilder: (ctx, i) => _PropertyCard(property: _filtered[i], imgUrl: _img(_filtered[i]), price: _price(_filtered[i]), location: _location(_filtered[i]), w: w),
                ),
              ),
        ),
      ]),
    );
  }

  Widget _buildError() => Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.wifi_off_rounded, size: 64, color: AppColors.textHint), const SizedBox(height: 16), Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)), const SizedBox(height: 20), ElevatedButton.icon(onPressed: _loadProperties, icon: const Icon(Icons.refresh_rounded), label: const Text('Retry'), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white))])));
  Widget _buildEmpty() => Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.home_work_outlined, size: 64, color: AppColors.textHint), const SizedBox(height: 16), const Text('No approved properties found.', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary, fontSize: 16)), const SizedBox(height: 8), const Text('Properties appear here once admin approves them.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)), const SizedBox(height: 20), ElevatedButton.icon(onPressed: _loadProperties, icon: const Icon(Icons.refresh_rounded), label: const Text('Refresh'), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white))])));
}

class _PropertyCard extends StatelessWidget {
  final Map<String, dynamic> property;
  final String imgUrl, price, location;
  final double w;
  const _PropertyCard({required this.property, required this.imgUrl, required this.price, required this.location, required this.w});

  @override
  Widget build(BuildContext context) {
    final name = property['name']?.toString() ?? 'Property';
    final type = property['type']?.toString() ?? 'apartment';
    final beds = property['bedrooms']?.toString();
    final baths = property['bathrooms']?.toString();
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/tenant_property_detail', arguments: property),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
              child: SizedBox(height: 180, width: double.infinity,
                child: imgUrl.isNotEmpty
                  ? Image.network(imgUrl, fit: BoxFit.cover, errorBuilder: (_, __, _) => _placeholder())
                  : _placeholder()),
            ),
            Positioned(top: 12, left: 12, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(8)), child: Text(type[0].toUpperCase() + type.substring(1), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)))),
            Positioned(top: 10, right: 10, child: GestureDetector(onTap: () => _saveProperty(context), child: Container(padding: const EdgeInsets.all(8), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.favorite_border_rounded, color: AppColors.error, size: 20)))),
          ]),
          Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Row(children: [const Icon(Icons.location_on_rounded, size: 13, color: AppColors.textSecondary), const SizedBox(width: 3), Expanded(child: Text(location, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis))]),
            const SizedBox(height: 10),
            Row(children: [
              Text(price, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
              const Spacer(),
              if (beds != null) _chip(Icons.bed_rounded, ' bd'),
              if (baths != null) ...[const SizedBox(width: 8), _chip(Icons.bathtub_rounded, ' ba')],
            ]),
          ])),
        ]),
      ),
    );
  }

  Widget _placeholder() => Container(color: AppColors.inputBg, child: const Center(child: Icon(Icons.apartment_rounded, color: AppColors.textHint, size: 48)));
  Widget _chip(IconData icon, String label) => Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 13, color: AppColors.textSecondary), const SizedBox(width: 3), Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))]);

  Future<void> _saveProperty(BuildContext context) async {
    try {
      final id = property['id']?.toString() ?? '';
      if (id.isEmpty) return;
      await ApiClient().dio.post('//save');
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Property saved! ❤️'), backgroundColor: Color(0xFF27AE60)));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save property.')));
    }
  }
}
