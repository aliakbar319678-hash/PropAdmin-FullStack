import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';

class TenantSavedPropertiesScreen extends StatefulWidget {
  const TenantSavedPropertiesScreen({super.key});
  @override
  State<TenantSavedPropertiesScreen> createState() => _TenantSavedPropertiesScreenState();
}

class _TenantSavedPropertiesScreenState extends State<TenantSavedPropertiesScreen> {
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

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(title: const Text('Saved Homes')),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _properties.isEmpty
                ? const Center(child: Text('No saved properties.', style: TextStyle(color: AppColors.textSecondary)))
                : RefreshIndicator(
                    onRefresh: _loadSaved,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPadding + 20),
                      itemCount: _properties.length,
                      itemBuilder: (context, index) {
                        return _buildSavedPropertyCard(context, _properties[index]);
                      },
                    ),
                  ),
      ),
    );
  }

  Widget _buildSavedPropertyCard(BuildContext context, Map<String, dynamic> property) {
    final name = property['name']?.toString() ?? 'Property';
    final rentAmt = property['monthly_rent']?.toString() ?? property['price']?.toString() ?? '0';
    final formattedRent = '\$${double.tryParse(rentAmt)?.toStringAsFixed(0) ?? rentAmt} / mo';
    
    String imgUrl = '';
    final imgs = property['images'];
    if (imgs is List && imgs.isNotEmpty) {
      final first = imgs[0];
      if (first is Map) {
        imgUrl = first['url']?.toString() ?? '';
      } else {
        imgUrl = first.toString();
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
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
                  height: 160,
                  width: double.infinity,
                  child: imgUrl.isNotEmpty
                      ? Image.network(imgUrl, fit: BoxFit.cover, errorBuilder: (_, __, _) => _placeholder())
                      : _placeholder(),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.favorite, color: AppColors.error),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: AppTextStyles.headlineMedium, overflow: TextOverflow.ellipsis, maxLines: 1),
                      const SizedBox(height: 4),
                      Text(formattedRent, style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                TextButton(
                  onPressed: () {
                    // Just local mock removal for now, since un-save route isn't defined explicitly yet.
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Removed locally.')));
                    setState(() => _properties.remove(property));
                  },
                  child: const Text('Remove', style: TextStyle(color: AppColors.error)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() => Container(color: AppColors.inputBg, child: const Center(child: Icon(Icons.image, color: AppColors.textHint, size: 40)));
}
