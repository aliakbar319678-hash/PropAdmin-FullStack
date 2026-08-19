import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenant_and_landlord_application/provider/landlord_provider.dart';
import 'package:tenant_and_landlord_application/provider/landlord_state.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';

class EditPropertyScreen extends ConsumerStatefulWidget {
  const EditPropertyScreen({super.key});

  @override
  ConsumerState<EditPropertyScreen> createState() => _EditPropertyScreenState();
}

class _EditPropertyScreenState extends ConsumerState<EditPropertyScreen> {
  final _formKey = GlobalKey<FormState>();

  late Property _property;
  bool _initialized = false;

  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _postalCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  String _selectedType = 'apartment';
  final String _countryCode = 'US';
  final Set<String> _selectedAmenities = {};
  bool _isSubmitting = false;

  bool _requireNameChange = false;
  bool _requireDescChange = false;
  bool _requirePriceChange = false;
  bool _requireAddressChange = false;
  bool _requireImageChange = false;
  bool _requireUnitChange = false;

  bool _hasResolvedRejection = false;

  final _houseBedsCtrl = TextEditingController();
  final _houseBathsCtrl = TextEditingController();
  final _houseSqftCtrl = TextEditingController();
  final _houseYardCtrl = TextEditingController();
  final _commercialSqftCtrl = TextEditingController();
  final _commercialZoningCtrl = TextEditingController();
  final _aptTotalUnitsCtrl = TextEditingController();
  final _aptFloorCountCtrl = TextEditingController();
  String _commercialCategory = 'Office';

  // Image picking
  Uint8List? _pickedImageBytes;
  String? _pickedFileName;

  static const _propertyTypes = [
    ('apartment', 'Apartment', Icons.apartment_rounded),
    ('house', 'House', Icons.house_rounded),
    ('commercial', 'Commercial', Icons.store_rounded),
    ('loft', 'Loft', Icons.roofing_rounded),
    ('studio', 'Studio', Icons.meeting_room_rounded),
  ];

  static const _amenityOptions = [
    ('parking', 'Parking', Icons.local_parking_rounded),
    ('gym', 'Gym', Icons.fitness_center_rounded),
    ('pool', 'Pool', Icons.pool_rounded),
    ('wifi', 'Wi-Fi', Icons.wifi_rounded),
    ('ac', 'A/C', Icons.ac_unit_rounded),
    ('laundry', 'Laundry', Icons.local_laundry_service_rounded),
    ('security', 'Security', Icons.security_rounded),
    ('elevator', 'Elevator', Icons.elevator_rounded),
    ('pet_friendly', 'Pet Friendly', Icons.pets_rounded),
    ('furnished', 'Furnished', Icons.chair_rounded),
    ('balcony', 'Balcony', Icons.balcony_rounded),
    ('storage', 'Storage', Icons.storage_rounded),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is Property) {
        _property = arg;
        
        if (_property.verificationStatus == 'rejected' || _property.verificationStatus == 'needs_revision') {
          final r = _property.rejectionReason?.toLowerCase() ?? '';
          if (r.contains('name') || r.contains('title')) _requireNameChange = true;
          if (r.contains('desc') || r.contains('detail') || r.contains('info')) _requireDescChange = true;
          if (r.contains('price') || r.contains('rent') || r.contains('amount')) _requirePriceChange = true;
          if (r.contains('address') || r.contains('location') || r.contains('city')) _requireAddressChange = true;
          if (r.contains('image') || r.contains('photo') || r.contains('picture') || r.contains('pic')) _requireImageChange = true;
          if (r.contains('unit') || r.contains('room') || r.contains('bath') || r.contains('bed')) _requireUnitChange = true;
        }
        _nameCtrl.text = _property.name;
        _descCtrl.text = _property.description;
        _priceCtrl.text = _property.monthlyRent > 0 ? _property.monthlyRent.toStringAsFixed(0) : '';
        _selectedType = _property.type.isNotEmpty ? _property.type.toLowerCase() : 'apartment';

        // Parse address parts if available
        final addressParts = _property.address.split(', ');
        if (addressParts.isNotEmpty) _addressCtrl.text = addressParts[0];
        if (addressParts.length > 1) _cityCtrl.text = addressParts[1];
        if (addressParts.length > 2) _stateCtrl.text = addressParts[2];

        _selectedAmenities.addAll(_property.amenities.map((a) => a.toLowerCase()));

        final meta = _property.metadata;
        if (['house', 'loft', 'studio'].contains(_selectedType)) {
          _houseBedsCtrl.text = meta['bedrooms']?.toString() ?? '';
          _houseBathsCtrl.text = meta['bathrooms']?.toString() ?? '';
          _houseSqftCtrl.text = meta['square_feet']?.toString() ?? '';
          _houseYardCtrl.text = meta['yard_parking']?.toString() ?? '';
        } else if (_selectedType == 'commercial') {
          _commercialSqftCtrl.text = meta['usable_sqft']?.toString() ?? '';
          _commercialZoningCtrl.text = meta['zoning']?.toString() ?? '';
          if (['Office', 'Retail', 'Industrial'].contains(meta['category'])) {
            _commercialCategory = meta['category'];
          }
        } else if (_selectedType == 'apartment') {
          _aptTotalUnitsCtrl.text = meta['total_units']?.toString() ?? '';
          _aptFloorCountCtrl.text = meta['floor_count']?.toString() ?? '';
        }
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _postalCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _houseBedsCtrl.dispose();
    _houseBathsCtrl.dispose();
    _houseSqftCtrl.dispose();
    _houseYardCtrl.dispose();
    _commercialSqftCtrl.dispose();
    _commercialZoningCtrl.dispose();
    _aptTotalUnitsCtrl.dispose();
    _aptFloorCountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _pickedImageBytes = bytes;
          _pickedFileName = image.name;
        });
      }
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Permission denied or error: ${e.message}'),
          backgroundColor: AppColors.error,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to pick image: $e'),
          backgroundColor: AppColors.error,
        ));
      }
    }
  }

  Future<void> _submitEdit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_requireNameChange && _nameCtrl.text.trim() == _property.name) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please update the Property Name as requested by Admin.'), backgroundColor: AppColors.error));
      return;
    }
    if (_requireDescChange && _descCtrl.text.trim() == _property.description) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please update the Description as requested by Admin.'), backgroundColor: AppColors.error));
      return;
    }
    if (_requirePriceChange && (_priceCtrl.text.trim() == (_property.monthlyRent > 0 ? _property.monthlyRent.toStringAsFixed(0) : ''))) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please update the Price as requested by Admin.'), backgroundColor: AppColors.error));
      return;
    }
    if (_requireAddressChange && _addressCtrl.text.trim() == (_property.address.split(', ').isNotEmpty ? _property.address.split(', ')[0] : '')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please update the Address as requested by Admin.'), backgroundColor: AppColors.error));
      return;
    }
    if (_requireImageChange && _pickedImageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please upload a new Image as requested by Admin.'), backgroundColor: AppColors.error));
      return;
    }

    final isRejected = _property.verificationStatus == 'rejected' || _property.verificationStatus == 'needs_revision';
    if (isRejected) {
      if (!_hasResolvedRejection) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You must confirm that you have resolved the Admin\'s rejection reason before resubmitting.'), backgroundColor: AppColors.error));
        return;
      }

      bool isDirty = _nameCtrl.text.trim() != _property.name ||
          _descCtrl.text.trim() != _property.description ||
          _priceCtrl.text.trim() != (_property.monthlyRent > 0 ? _property.monthlyRent.toStringAsFixed(0) : '') ||
          _addressCtrl.text.trim() != (_property.address.split(', ').isNotEmpty ? _property.address.split(', ')[0] : '') ||
          _pickedImageBytes != null ||
          _selectedType != (_property.type.isNotEmpty ? _property.type.toLowerCase() : 'apartment');

      if (!isDirty && !_requireUnitChange) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You have not made any changes to the property. Please fulfill the rejection reason.'), backgroundColor: AppColors.error));
        return;
      }
    }

    final isApproved = _property.verificationStatus == 'approved';

    // If the property is live (approved), warn the landlord it needs re-approval
    if (isApproved) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.admin_panel_settings_rounded, color: Colors.orange, size: 22),
              SizedBox(width: 8),
              Text('Admin Approval Required', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          content: const Text(
            'This property is currently LIVE and visible to tenants.\n\nEditing it will take it OFFLINE until an admin re-approves your changes.\n\nDo you want to continue?',
            style: TextStyle(fontSize: 14, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Yes, Submit for Re-Approval', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _isSubmitting = true);

    try {
      final notifier = ref.read(landlordProvider.notifier);

      Map<String, dynamic> metadata = {};
      if (['house', 'loft', 'studio'].contains(_selectedType)) {
        metadata = {
          'bedrooms': int.tryParse(_houseBedsCtrl.text.trim()) ?? 0,
          'bathrooms': int.tryParse(_houseBathsCtrl.text.trim()) ?? 0,
          'square_feet': int.tryParse(_houseSqftCtrl.text.trim()) ?? 0,
          'yard_parking': _houseYardCtrl.text.trim(),
        };
      } else if (_selectedType == 'commercial') {
        metadata = {
          'category': _commercialCategory,
          'usable_sqft': int.tryParse(_commercialSqftCtrl.text.trim()) ?? 0,
          'zoning': _commercialZoningCtrl.text.trim(),
        };
      } else if (_selectedType == 'apartment') {
        metadata = {
          'total_units': int.tryParse(_aptTotalUnitsCtrl.text.trim()) ?? 0,
          'floor_count': int.tryParse(_aptFloorCountCtrl.text.trim()) ?? 0,
        };
      }

      final payload = <String, dynamic>{
        'name': _nameCtrl.text.trim(),
        'type': _selectedType,
        if (_addressCtrl.text.trim().isNotEmpty) 'addressLine1': _addressCtrl.text.trim(),
        if (_cityCtrl.text.trim().isNotEmpty) 'city': _cityCtrl.text.trim(),
        if (_stateCtrl.text.trim().isNotEmpty) 'stateProvince': _stateCtrl.text.trim(),
        if (_postalCtrl.text.trim().isNotEmpty) 'postalCode': _postalCtrl.text.trim(),
        'countryCode': _countryCode,
        'description': _descCtrl.text.trim(),
        'amenities': _selectedAmenities.toList(),
        if (_priceCtrl.text.trim().isNotEmpty) 'price': double.tryParse(_priceCtrl.text.trim()) ?? 0.0,
        if (metadata.isNotEmpty) 'metadata': metadata,
      };

      if (isApproved || _property.verificationStatus == 'rejected' || _property.verificationStatus == 'needs_revision') {
        // Edit + send back to admin for re-approval
        await notifier.submitPropertyEditForApproval(_property.id, payload);
      } else {
        // Pending: just update, no need to touch status.
        await notifier.updateProperty(_property.id, payload);
      }

      // Upload image if a new image was picked
      if (_pickedImageBytes != null && _pickedFileName != null) {
        await notifier.uploadPropertyImage(_property.id, _pickedImageBytes!, _pickedFileName!);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(isApproved
              ? '✅ Changes submitted! Awaiting admin approval before going live again.'
              : '✅ Property updated successfully!'),
          backgroundColor: isApproved ? Colors.orange : const Color(0xFF27AE60),
          duration: const Duration(seconds: 3),
        ));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to update property: ${e.toString()}'),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 16),
        child: Text(
          text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
      );

  Widget _field(
    String hint,
    TextEditingController ctrl, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool required = true,
  }) =>
      TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 13),
          filled: true,
          fillColor: AppColors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error)),
        ),
        validator: validator ??
            (v) {
              if (required && (v == null || v.trim().isEmpty)) return 'This field is required';
              return null;
            },
      );

  Widget _sectionCard({required String title, required IconData icon, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, size: 16, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            ],
          ),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Edit Property', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: w * 0.05, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_property.verificationStatus == 'rejected' || _property.verificationStatus == 'needs_revision')
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Admin Revision Required', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 14)),
                            const SizedBox(height: 4),
                            Text(
                              _property.rejectionReason ?? 'Please update the requested fields before resubmitting.',
                              style: const TextStyle(color: AppColors.error, fontSize: 13, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              if (_property.verificationStatus == 'rejected' || _property.verificationStatus == 'needs_revision')
                Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: CheckboxListTile(
                    title: const Text(
                      'I confirm that I have resolved the admin\'s requested changes and updated the details accordingly.',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                    value: _hasResolvedRejection,
                    onChanged: (val) => setState(() => _hasResolvedRejection = val ?? false),
                    activeColor: AppColors.primary,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ),

              // Image Upload Card
              _sectionCard(
                title: 'Property Image',
                icon: Icons.image_rounded,
                children: [
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: double.infinity,
                      height: 160,
                      decoration: BoxDecoration(
                        color: AppColors.scaffoldBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border, width: 1.5),
                        image: _pickedImageBytes != null
                            ? DecorationImage(image: MemoryImage(_pickedImageBytes!), fit: BoxFit.cover)
                            : (_property.imageUrl.startsWith('http')
                                ? DecorationImage(image: NetworkImage(_property.imageUrl), fit: BoxFit.cover)
                                : null),
                      ),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                _pickedImageBytes != null ? 'Change Picked Image' : 'Upload New Image',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Basic Info
              _sectionCard(
                title: 'Basic Information',
                icon: Icons.info_outline_rounded,
                children: [
                  _label('Property Name *'),
                  _field('Property Name', _nameCtrl),
                  _label('Monthly Rent (\$)'),
                  _field('e.g. 2500', _priceCtrl, keyboardType: TextInputType.number, required: false, validator: (_) => null),
                  _label('Description'),
                  _field('Property description', _descCtrl, maxLines: 3, required: false, validator: (_) => null),
                ],
              ),

              const SizedBox(height: 16),

              // Property Type
              _sectionCard(
                title: 'Property Type *',
                icon: Icons.category_rounded,
                children: [
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _propertyTypes.map((t) {
                      final isSelected = _selectedType == t.$1;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedType = t.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : AppColors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(t.$3, size: 16, color: isSelected ? AppColors.white : AppColors.textSecondary),
                              const SizedBox(width: 6),
                              Text(t.$2, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isSelected ? AppColors.white : AppColors.textPrimary)),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Address
              _sectionCard(
                title: 'Address',
                icon: Icons.location_on_rounded,
                children: [
                  _label('Street Address'),
                  _field('Street Address', _addressCtrl, required: false, validator: (_) => null),
                  _label('City'),
                  _field('City', _cityCtrl, required: false, validator: (_) => null),
                  Row(
                    children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _label('State / Province'),
                          _field('State', _stateCtrl, required: false, validator: (_) => null),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _label('Postal Code'),
                          _field('Postal Code', _postalCtrl, keyboardType: TextInputType.number, required: false, validator: (_) => null),
                        ]),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Dynamic Fields based on property type
              if (['house', 'loft', 'studio'].contains(_selectedType))
                _sectionCard(
                  title: '$_selectedType Details',
                  icon: Icons.home_rounded,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_label('Bedrooms'), _field('e.g. 3', _houseBedsCtrl, keyboardType: TextInputType.number, required: false, validator: (_) => null)])),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_label('Bathrooms'), _field('e.g. 2', _houseBathsCtrl, keyboardType: TextInputType.number, required: false, validator: (_) => null)])),
                      ],
                    ),
                    _label('Square Feet'),
                    _field('e.g. 1500', _houseSqftCtrl, keyboardType: TextInputType.number, required: false, validator: (_) => null),
                    _label('Yard / Parking Info'),
                    _field('e.g. 2 car garage, fenced yard', _houseYardCtrl, required: false, validator: (_) => null),
                  ],
                )
              else if (_selectedType == 'commercial')
                _sectionCard(
                  title: 'Commercial Details',
                  icon: Icons.storefront_rounded,
                  children: [
                    _label('Category'),
                    DropdownButtonFormField<String>(
                      initialValue: _commercialCategory,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Office', child: Text('Office')),
                        DropdownMenuItem(value: 'Retail', child: Text('Retail')),
                        DropdownMenuItem(value: 'Industrial', child: Text('Industrial')),
                      ],
                      onChanged: (v) => setState(() => _commercialCategory = v ?? 'Office'),
                    ),
                    _label('Usable Sq Ft'),
                    _field('e.g. 3000', _commercialSqftCtrl, keyboardType: TextInputType.number, required: false, validator: (_) => null),
                    _label('Zoning Code'),
                    _field('e.g. C-1', _commercialZoningCtrl, required: false, validator: (_) => null),
                  ],
                )
              else if (_selectedType == 'apartment')
                _sectionCard(
                  title: 'Apartment Building Details',
                  icon: Icons.business_rounded,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_label('Total Units'), _field('e.g. 12', _aptTotalUnitsCtrl, keyboardType: TextInputType.number, required: false, validator: (_) => null)])),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_label('Floor Count'), _field('e.g. 3', _aptFloorCountCtrl, keyboardType: TextInputType.number, required: false, validator: (_) => null)])),
                      ],
                    ),
                  ],
                ),

              if (['house', 'loft', 'studio', 'commercial', 'apartment'].contains(_selectedType))
                const SizedBox(height: 16),

              // Amenities
              _sectionCard(
                title: 'Amenities',
                icon: Icons.star_outline_rounded,
                children: [
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _amenityOptions.map((a) {
                      final isSelected = _selectedAmenities.contains(a.$1);
                      return GestureDetector(
                        onTap: () => setState(() {
                          if (isSelected) {
                            _selectedAmenities.remove(a.$1);
                          } else {
                            _selectedAmenities.add(a.$1);
                          }
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : AppColors.scaffoldBg,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: isSelected ? AppColors.primary : AppColors.border, width: isSelected ? 1.5 : 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(a.$3, size: 14, color: isSelected ? AppColors.primary : AppColors.textSecondary),
                              const SizedBox(width: 6),
                              Text(a.$2, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isSelected ? AppColors.primary : AppColors.textPrimary)),
                              if (isSelected) ...[
                                const SizedBox(width: 4),
                                const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.primary),
                              ],
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitEdit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 2,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Text('Save Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
