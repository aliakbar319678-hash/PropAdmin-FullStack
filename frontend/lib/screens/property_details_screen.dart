import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/core/router/app_routes.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';
import 'package:tenant_and_landlord_application/widgets/common/tl_mock_map.dart';
import 'package:tenant_and_landlord_application/core/api_client.dart';
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:tenant_and_landlord_application/provider/auth_provider.dart';

// Simple list of images for the carousel (replace with real URLs as needed)
const List<String> _detailImages = [
  'https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?w=800&q=80',
  'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?w=800&q=80',
  'https://images.unsplash.com/photo-1580587771525-78b9dba3b914?w=800&q=80',
];

class PropertyDetailsScreen extends ConsumerStatefulWidget {
  const PropertyDetailsScreen({super.key});

  @override
  ConsumerState<PropertyDetailsScreen> createState() => _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends ConsumerState<PropertyDetailsScreen> {
  Map<String, dynamic>? _fetchedProperty;
  bool _isFetchingProperty = false;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      String? propertyId;
      if (args is Map<String, dynamic>) {
        propertyId = (args['property'] as Map<String, dynamic>?)?['id']?.toString() ?? args['id']?.toString();
      }
      if (propertyId != null && propertyId.isNotEmpty) {
        _fetchFullProperty(propertyId);
      }
    });
  }

  Future<void> _fetchFullProperty(String id) async {
    if (!mounted) return;
    setState(() => _isFetchingProperty = true);
    try {
      final resp = await ApiClient().dio.get('${ApiConstants.properties}/$id');
      if (resp.statusCode == 200 && resp.data['success'] == true) {
        if (mounted) {
          setState(() {
            _fetchedProperty = Map<String, dynamic>.from(resp.data['data'] as Map);
            _isSaved = _fetchedProperty?['is_saved'] == true || _fetchedProperty?['saved'] == true;
            _isFetchingProperty = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch property detail: $e');
      if (mounted) setState(() => _isFetchingProperty = false);
    }
  }
  Future<void> _handleGuestAction(BuildContext context, VoidCallback onLoggedIn) async {
    final token = await ApiClient().getToken();
    if (token == null || token.isEmpty) {
      if (!context.mounted) return;
      showModalBottomSheet(
        context: context,
        backgroundColor: AppColors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Account Required',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Please sign in or create a quick account to apply for this property or contact the landlord.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Cancel', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ref.read(registerProvider.notifier).updateSelectedRole('tenant');
                        ref.read(registerProvider.notifier).setLoginMode(true);
                        Navigator.pushNamed(context, '/register');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Sign In / Register', style: TextStyle(color: AppColors.white, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } else {
      try {
        final res = await ApiClient().dio.get(ApiConstants.me);
        if (res.statusCode == 200) {
          final data = res.data['data'];
          final kycStatus = data['kyc_status'] ?? 'unverified';
          if (kycStatus != 'verified' && kycStatus != 'approved') {
            if (!context.mounted) return;
            showModalBottomSheet(
              context: context,
              backgroundColor: AppColors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              builder: (ctx) => Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Account Verification Required',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Your tenant account is currently undergoing admin verification. You will be able to apply to units once your profile is approved by the Admin.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Dismiss', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.pushNamed(context, '/account_status');
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Check Status', style: TextStyle(color: AppColors.white, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
            return;
          }
        }
      } catch (_) {}

      onLoggedIn();
    }
  }

  void _showShareModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Share Property',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.inputBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.link, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'https://propadmin.app/property/skyline-view-lofts',
                      style: TextStyle(color: AppColors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Property link copied!')),
                      );
                    },
                    child: const Text('Copy'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showScheduleTourModal(BuildContext context) {
    DateTime? selectedDate;
    TimeOfDay? selectedTime;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Schedule a Tour',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              
              // Date Picker
              const Text('Select Date', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: const ColorScheme.light(
                            primary: AppColors.primary,
                            onPrimary: AppColors.white,
                            onSurface: AppColors.textPrimary,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (date != null) {
                    setState(() => selectedDate = date);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        selectedDate != null
                            ? '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                            : 'Choose a date',
                        style: TextStyle(
                          color: selectedDate != null ? AppColors.textPrimary : AppColors.textSecondary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Time Picker
              const Text('Select Time', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: const ColorScheme.light(
                            primary: AppColors.primary,
                            onPrimary: AppColors.white,
                            onSurface: AppColors.textPrimary,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (time != null) {
                    setState(() => selectedTime = time);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.access_time_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        selectedTime != null
                            ? selectedTime!.format(context)
                            : 'Choose a time',
                        style: TextStyle(
                          color: selectedTime != null ? AppColors.textPrimary : AppColors.textSecondary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (selectedDate == null || selectedTime == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please select both date and time')),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), shape: BoxShape.circle),
                              child: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 36),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Tour Scheduled!',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Your tour is set for ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year} at ${selectedTime!.format(context)}.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
                            ),
                          ],
                        ),
                        actions: [
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text('Okay', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Confirm Schedule', style: TextStyle(color: AppColors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final pad = w * 0.05; // standard horizontal padding

    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    // Prefer fully-fetched property from API; fallback to nav args
    final property = _fetchedProperty ?? (args?['property'] as Map<String, dynamic>? ?? args ?? {});
    final propertyId = property['id']?.toString();
    final propertyName = property['title']?.toString() ?? property['name']?.toString() ?? 'Unnamed Property';

    // landlordId — needed for application draft
    final landlordId = (property['owner'] is Map)
        ? (property['owner'] as Map)['id']?.toString()
        : property['landlord_id']?.toString();

    final units = property['units'] as List<dynamic>?;
    final vacantUnits = units?.where((u) {
      final status = (u as Map<String, dynamic>?)?['status']?.toString() ?? '';
      return status == 'vacant' || status == 'available';
    }).toList();
    final firstUnit = (vacantUnits != null && vacantUnits.isNotEmpty)
        ? vacantUnits.first as Map<String, dynamic>
        : (units != null && units.isNotEmpty)
            ? units.first as Map<String, dynamic>
            : null;
    final unitId = firstUnit?['id']?.toString();
    final unitName = firstUnit?['unit_number']?.toString() ?? firstUnit?['name']?.toString() ?? 'Unit';

    // Address
    final parts = [property['address_line1']?.toString() ?? '', property['city']?.toString() ?? '', property['state_province']?.toString() ?? ''].where((s) => s.isNotEmpty).toList();
    final location = parts.isNotEmpty ? parts.join(', ') : 'Location unavailable';

    // Rent
    final rentRaw = property['rent_amount'] ?? property['price'];
    final rentStr = rentRaw != null ? '\$${double.tryParse(rentRaw.toString())?.toStringAsFixed(0) ?? rentRaw}' : 'Price on request';

    // Images
    List<String> images = [];
    dynamic rawImages = property['images'];
    
    if (rawImages is String) {
      try {
        rawImages = jsonDecode(rawImages);
      } catch (_) {}
    }
    
    if (rawImages is List) {
      for (var img in rawImages) {
        String url = '';
        if (img is Map) {
          url = img['url']?.toString() ?? '';
        } else if (img is String) {
          url = img;
        } else {
          url = img.toString();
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
        if (url.isNotEmpty) images.add(url);
      }
    }
    if (images.isEmpty) images = _detailImages;

    // Quick info
    final beds = firstUnit?['bedrooms']?.toString() ?? property['bedrooms']?.toString() ?? '0';
    final baths = firstUnit?['bathrooms']?.toString() ?? property['bathrooms']?.toString() ?? '0';
    final sqft = firstUnit?['square_feet']?.toString() ?? property['square_feet']?.toString() ?? '0';

    // Description
    final desc = property['description']?.toString() ?? 'This property is ready for its next tenant. Please contact the landlord for more details or to schedule a tour.';

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        bottom: _isFetchingProperty
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  backgroundColor: AppColors.border,
                  color: AppColors.primary,
                  minHeight: 3,
                ),
              )
            : null,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary, size: w * 0.06),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'T&L',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: w * 0.05,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(Icons.share_outlined, color: AppColors.textSecondary, size: w * 0.055),
            onPressed: () => _handleGuestAction(context, () {
              _showShareModal(context);
            }),
          ),
          IconButton(
            icon: Icon(_isSaved ? Icons.favorite : Icons.favorite_border_rounded, color: _isSaved ? AppColors.error : AppColors.textSecondary, size: w * 0.055),
            onPressed: () => _handleGuestAction(context, () async {
              try {
                if (propertyId != null && propertyId.isNotEmpty) {
                  final resp = await ApiClient().dio.post('${ApiConstants.properties}/$propertyId/save');
                  final msg = resp.data?['data']?['message'] ?? 'Saved status updated!';
                  if (context.mounted) {
                    setState(() {
                      _isSaved = !_isSaved; // Toggle state locally
                    });
                    ScaffoldMessenger.of(context).clearSnackBars();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(msg),
                      backgroundColor: const Color(0xFF27AE60),
                      duration: const Duration(seconds: 2),
                    ));
                  }
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Failed to update saved status.'),
                    backgroundColor: AppColors.error,
                  ));
                }
              }
            }),
          ),
          SizedBox(width: w * 0.02),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: w * 0.04),
            // Image Carousel Slider
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _imageCarousel(images),
              ),
            ),
            
            SizedBox(height: w * 0.05),
            
            // -- Title & Location --
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    propertyName,
                    style: TextStyle(
                      fontSize: w * 0.055,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: w * 0.02),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_on_outlined, color: AppColors.textSecondary, size: w * 0.045),
                      SizedBox(width: w * 0.015),
                      Expanded(
                        child: Text(
                          location,
                          style: TextStyle(
                            fontSize: w * 0.035,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(height: w * 0.05),

            // -- Monthly Rent Banner --
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: w * 0.04),
                decoration: BoxDecoration(
                  color: const Color(0xFFD8EEFF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      'MONTHLY RENT',
                      style: TextStyle(
                        fontSize: w * 0.032,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary.withValues(alpha: 0.8),
                        letterSpacing: 1.0,
                      ),
                    ),
                    SizedBox(height: w * 0.01),
                    Text(
                      rentStr,
                      style: TextStyle(
                        fontSize: w * 0.06,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: w * 0.05),

            // -- Quick Info Row --
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: Row(
                children: [
                  _infoBox(w, Icons.bed_outlined, beds, 'Bedrooms'),
                  _infoDivider(w),
                  _infoBox(w, Icons.bathtub_outlined, baths, 'Bathrooms'),
                  _infoDivider(w),
                  _infoBox(w, Icons.square_foot_outlined, sqft, 'Square Feet'),
                ],
              ),
            ),

            SizedBox(height: w * 0.06),

            // -- Availability Date --
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: Row(
                children: [
                  Icon(Icons.calendar_month_outlined, color: AppColors.secondary, size: w * 0.045),
                  SizedBox(width: w * 0.02),
                  Builder(
                    builder: (context) {
                      String dateStr = 'Immediately';
                      final updated = property['updated_at'] ?? property['created_at'];
                      if (updated != null) {
                        try {
                          final d = DateTime.parse(updated.toString());
                          const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                          dateStr = '${months[d.month - 1]} ${d.day}, ${d.year}';
                        } catch (_) {}
                      }
                      return Text(
                        'Available: $dateStr',
                        style: TextStyle(
                          fontSize: w * 0.035,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      );
                    }
                  ),
                ],
              ),
            ),

            SizedBox(height: w * 0.06),

            // -- Property Description --
            _sectionContainer(
              w,
              'Property Description',
              Text(
                desc,
                style: TextStyle(
                  fontSize: w * 0.036,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ),

            // -- Apartment Amenities --
            Builder(builder: (context) {
              final rawAmenities = property['amenities'];
              List<String> realAmenities = [];
              if (rawAmenities is String) {
                try { realAmenities = List<String>.from(jsonDecode(rawAmenities)); } catch (_) {}
              } else if (rawAmenities is List) {
                realAmenities = rawAmenities.map((e) => e.toString()).toList();
              }
              if (realAmenities.isEmpty) return const SizedBox.shrink();
              return _sectionContainer(
                w,
                'Apartment Amenities',
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 3.5,
                    mainAxisSpacing: w * 0.03,
                    crossAxisSpacing: w * 0.03,
                  ),
                  itemCount: realAmenities.length,
                  itemBuilder: (ctx, i) => _amenityItem(w, Icons.check_circle_outline, realAmenities[i]),
                ),
              );
            }),

            // -- Location Map --
            _sectionContainer(
              w,
              'Location',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    SizedBox(
                      height: w * 0.5,
                      width: double.infinity,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: const TLMockMap(
                          initialZoom: 1.2,
                          showZoomControls: false,
                        ),
                      ),
                    ),
                  SizedBox(height: w * 0.04),
                    GestureDetector(
                      onTap: () async {
                        final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(location)}');
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri);
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: w * 0.02),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    location,
                                    style: TextStyle(
                                      fontSize: w * 0.038,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: w * 0.02),
                            Text(
                              'Open in Maps ↗',
                              style: TextStyle(
                                fontSize: w * 0.032,
                                fontWeight: FontWeight.w600,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ),

            // -- Fees Breakdown --
            Builder(builder: (context) {
              final secDep = firstUnit?['deposit_amount']?.toString() ?? property['security_deposit']?.toString() ?? '1,200';
              final utils = property['monthly_utilities']?.toString() ?? '150';
              final petRent = property['pet_rent']?.toString() ?? '50';
              final appFee = property['application_fee']?.toString() ?? '45';
              return _sectionContainer(
                w,
                'Fees Breakdown',
                Column(
                  children: [
                    _feeRow(w, 'Security Deposit', '\$$secDep', false),
                    SizedBox(height: w * 0.03),
                    _feeRow(w, 'Monthly Utilities', '\$$utils', true, subtitle: 'Estimated average'),
                    SizedBox(height: w * 0.03),
                    _feeRow(w, 'Pet Rent', '\$$petRent/mo', false),
                    SizedBox(height: w * 0.03),
                    _feeRow(w, 'Application Fee', '\$$appFee', false),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: w * 0.04),
                    child: Divider(color: AppColors.border, height: 1),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Move-In',
                        style: TextStyle(
                          fontSize: w * 0.04,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        rentStr,
                        style: TextStyle(
                          fontSize: w * 0.045,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: w * 0.04),
                  Container(
                    padding: EdgeInsets.all(w * 0.035),
                    decoration: BoxDecoration(
                      color: AppColors.scaffoldBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.verified_user_outlined, color: AppColors.secondary, size: w * 0.045),
                        SizedBox(width: w * 0.03),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Guaranteed Price',
                                style: TextStyle(
                                  fontSize: w * 0.034,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Rent prices are locked for 24 hours after your application is started.',
                                style: TextStyle(
                                  fontSize: w * 0.028,
                                  color: AppColors.textSecondary,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
            }),

            // -- Ask Question --
            Padding(
              padding: EdgeInsets.all(pad),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(w * 0.05),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Have a question?',
                      style: TextStyle(
                        fontSize: w * 0.04,
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
                      ),
                    ),
                    SizedBox(height: w * 0.02),
                    Text(
                      'Speak with our property management\nteam directly.',
                      style: TextStyle(
                        fontSize: w * 0.035,
                        color: AppColors.white.withValues(alpha: 0.8),
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: w * 0.05),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.white,
                          foregroundColor: AppColors.primary,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: w * 0.035),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: Icon(Icons.chat_bubble_outline_rounded, size: w * 0.05),
                        label: Text(
                          'Ask Question',
                          style: TextStyle(
                            fontSize: w * 0.038,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () => _handleGuestAction(context, () => Navigator.pushNamed(context, '/chat/detail')),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: w * 0.25), // Padding for bottom nav
          ],
        ),
      ),

      // -- Bottom Navigation --
      bottomSheet: Container(
        padding: EdgeInsets.symmetric(horizontal: pad, vertical: w * 0.04),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => _handleGuestAction(context, () async {
                try {
                  if (propertyId != null && propertyId.isNotEmpty) {
                    final resp = await ApiClient().dio.post('${ApiConstants.properties}/$propertyId/save');
                    final msg = resp.data?['data']?['message'] ?? 'Saved status updated!';
                    if (context.mounted) {
                      setState(() {
                        _isSaved = !_isSaved; // Toggle state locally
                      });
                      ScaffoldMessenger.of(context).clearSnackBars();
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(msg),
                        backgroundColor: const Color(0xFF27AE60),
                        duration: const Duration(seconds: 2),
                      ));
                    }
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).clearSnackBars();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Failed to update saved status.'),
                      backgroundColor: AppColors.error,
                    ));
                  }
                }
              }),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_isSaved ? Icons.favorite : Icons.favorite_border_rounded, color: _isSaved ? AppColors.error : AppColors.textSecondary, size: w * 0.06),
                  const SizedBox(height: 2),
                  Text(
                    'Save',
                    style: TextStyle(
                      fontSize: w * 0.028,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: w * 0.05),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: w * 0.035),
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _handleGuestAction(context, () {
                  _showScheduleTourModal(context);
                }),
                child: Text(
                  'Schedule Tour',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: w * 0.035,
                  ),
                ),
              ),
            ),
            SizedBox(width: w * 0.03),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: EdgeInsets.symmetric(vertical: w * 0.035),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _handleGuestAction(context, () {
                  // If multiple vacant units exist, let tenant choose one
                  final allVacant = (property['units'] as List<dynamic>?)?.where((u) {
                    final s = (u as Map<String, dynamic>?)?['status']?.toString() ?? '';
                    return s == 'vacant' || s == 'available';
                  }).toList();
                  if (allVacant != null && allVacant.length > 1) {
                    _showUnitSelector(context, allVacant, propertyId, propertyName, landlordId);
                  } else {
                    _applyDirectly(context, propertyId, unitId, propertyName, unitName, landlordId);
                  }
                }),
                child: Text(
                  'Apply to Unit',
                  style: TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: w * 0.035,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Shows a unit selection bottom sheet when multiple vacant units are available.
  void _showUnitSelector(
    BuildContext context,
    List<dynamic> units,
    String? propertyId,
    String propertyName,
    String? landlordId,
  ) {
    final w = MediaQuery.of(context).size.width;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.all(w * 0.05),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select a Unit',
              style: TextStyle(fontSize: w * 0.048, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            SizedBox(height: w * 0.04),
            ...units.map((u) {
              final unit = u as Map<String, dynamic>;
              final uName = unit['unit_number']?.toString() ?? 'Unit';
              final rent = unit['rent_amount'];
              final rentStr = rent != null ? '\$${double.tryParse(rent.toString())?.toStringAsFixed(0) ?? rent}/mo' : '';
              final beds = unit['bedrooms']?.toString() ?? '';
              final baths = unit['bathrooms']?.toString() ?? '';
              return GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  _applyDirectly(context, propertyId, unit['id']?.toString(), propertyName, uName, landlordId);
                },
                child: Container(
                  margin: EdgeInsets.only(bottom: w * 0.03),
                  padding: EdgeInsets.all(w * 0.04),
                  decoration: BoxDecoration(
                    color: AppColors.inputBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.door_front_door_outlined, color: AppColors.primary, size: w * 0.06),
                      SizedBox(width: w * 0.03),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Unit $uName', style: TextStyle(fontSize: w * 0.04, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                            if (beds.isNotEmpty || baths.isNotEmpty)
                              Text('$beds bed • $baths bath', style: TextStyle(fontSize: w * 0.032, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      if (rentStr.isNotEmpty)
                        Text(rentStr, style: TextStyle(fontSize: w * 0.038, fontWeight: FontWeight.w700, color: AppColors.secondary)),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }


  Future<void> _applyDirectly(
    BuildContext context,
    String? propertyId,
    String? unitId,
    String? propertyName,
    String? unitName,
    String? landlordId,
  ) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final meResp = await ApiClient().dio.get(ApiConstants.me);
      Map<String, dynamic> personalInfo = {};
      if (meResp.statusCode == 200 && meResp.data['success'] == true) {
        final userData = meResp.data['data'];
        personalInfo = {
          'fullName': userData['display_name'] ?? userData['legal_first_name'] ?? '',
          'email': userData['email'] ?? '',
        };
      }
      
      final res = await ApiClient().dio.post(
        ApiConstants.applicationDraft,
        data: {
          'unitId': unitId,
          'propertyId': propertyId,
          'landlordId': landlordId,
          'step': 5,
          'personalInfo': personalInfo,
          'incomeEmployment': {},
        },
      );
      
      Navigator.pop(context); // close loader
      
      if (res.statusCode == 200 || res.statusCode == 201) {
        final appId = res.data['data']['id'];
        Navigator.pushNamed(
          context,
          AppRoutes.applicationCheckout,
          arguments: {
            'applicationId': appId,
            'propertyId': propertyId,
            'unitId': unitId,
            'propertyName': propertyName,
            'unitName': unitName,
          },
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not create application draft.')));
      }
    } catch (e) {
      Navigator.pop(context); // close loader
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  // Simple carousel widget using PageView
  Widget _imageCarousel(List<String> images) {
    return _CarouselStateful(images: images);
  }

  Widget _infoBox(double w, IconData icon, String title, String subtitle) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.secondary, size: w * 0.06),
          SizedBox(height: w * 0.02),
          Text(
            title,
            style: TextStyle(
              fontSize: w * 0.038,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: w * 0.03,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoDivider(double w) {
    return Container(
      height: w * 0.1,
      width: 1,
      color: AppColors.border,
    );
  }

  Widget _sectionContainer(double w, String title, Widget child) {
    return Container(
      margin: EdgeInsets.only(left: w * 0.05, right: w * 0.05, bottom: w * 0.05),
      padding: EdgeInsets.all(w * 0.05),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: w * 0.042,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: w * 0.04),
          child,
        ],
      ),
    );
  }

  Widget _amenityItem(double w, IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(w * 0.02),
          decoration: BoxDecoration(
            color: AppColors.scaffoldBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.textPrimary, size: w * 0.045),
        ),
        SizedBox(width: w * 0.02),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: w * 0.032,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _feeRow(double w, String title, String amount, bool hasSubtitle, {String subtitle = ''}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: w * 0.035,
                color: AppColors.textSecondary,
              ),
            ),
            if (hasSubtitle) ...[
              SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: w * 0.025,
                  color: AppColors.textHint,
                ),
              ),
            ],
          ],
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: w * 0.038,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

// Helper stateful widget for the carousel
class _CarouselStateful extends StatefulWidget {
  final List<String> images;
  const _CarouselStateful({required this.images});

  @override
  State<_CarouselStateful> createState() => _CarouselStatefulState();
}

class _CarouselStatefulState extends State<_CarouselStateful> {
  int _current = 0;
  final PageController _controller = PageController();

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final images = widget.images;

    return Stack(
      children: [
        SizedBox(
          height: w * 0.6,
          child: PageView.builder(
            controller: _controller,
            itemCount: images.length,
            onPageChanged: (i) => setState(() => _current = i),
            itemBuilder: (ctx, index) => Image.network(
              images[index],
              fit: BoxFit.cover,
              width: double.infinity,
              errorBuilder: (context, error, stackTrace) => Container(color: AppColors.inputBg, child: const Icon(Icons.image_not_supported, size: 50, color: AppColors.textHint)),
            ),
          ),
        ),
        // Badge showing index / total
        Positioned(
          bottom: 12,
          right: 12,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: w * 0.03, vertical: w * 0.015),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${_current + 1}/${images.length}',
              style: TextStyle(color: AppColors.white, fontSize: w * 0.03, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        // Indicator dots
        Positioned(
          bottom: 16,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(images.length, (i) => _dot(i == _current, w)),
          ),
        ),
      ],
    );
  }

  // Reusable dot widget used by the carousel
  Widget _dot(bool active, double w) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: active ? w * 0.02 : w * 0.015,
      height: active ? w * 0.02 : w * 0.015,
      decoration: BoxDecoration(
        color: active ? AppColors.white : AppColors.white.withValues(alpha: 0.5),
        shape: BoxShape.circle,
      ),
    );
  }
}
