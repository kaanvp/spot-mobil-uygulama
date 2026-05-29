// lib/features/create_listing/presentation/screens/create_listing_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../listings/domain/entities/listing_entity.dart';
import '../../../listings/presentation/providers/listings_provider.dart';
import 'map_picker_screen.dart';
import '../../../../core/services/location_service.dart';

class CreateListingScreen extends ConsumerStatefulWidget {
  const CreateListingScreen({super.key});

  @override
  ConsumerState<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends ConsumerState<CreateListingScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  String _selectedCity = 'Yükleniyor...';
  String _selectedDistrict = 'Yükleniyor...';

  final _locationService = LocationService();
  List<TurkeyLocation> _provinces = [];
  List<String> _districts = [];

  @override
  void initState() {
    super.initState();
    _loadInitialLocation();
  }

  Future<void> _loadInitialLocation() async {
    final provinces = await _locationService.getAllProvinces();
    if (!mounted) return;

    setState(() {
      if (provinces.isNotEmpty) {
        _provinces = provinces;
        _selectedCity = provinces.first.name;
        _districts = provinces.first.districts;
        _selectedDistrict = _districts.isNotEmpty ? _districts.first : '';
      }
    });

    // Profildeki konum bilgilerini varsayılan olarak yükle
    final user = ref.read(authStateProvider).value;
    if (user != null) {
      setState(() {
        if (user.lat != null && user.lng != null) {
          _selectedLat = user.lat;
          _selectedLng = user.lng;
        }
        if (user.city != null && user.city!.isNotEmpty) {
          _selectedCity = user.city!;
          if (_provinces.isNotEmpty) {
            final province = _provinces.firstWhere(
              (p) => p.name == _selectedCity,
              orElse: () => _provinces.first,
            );
            _districts = province.districts;
          }
        }
        if (user.district != null && user.district!.isNotEmpty) {
          _selectedDistrict = user.district!;
        }
        if (user.fullAddress != null && user.fullAddress!.isNotEmpty) {
          _selectedFullAddress = user.fullAddress;
        }
      });
    }
  }

  /// Türkçe karakterleri İngilizce karşılıklarına çevirir: ğ→g, ü→u, ş→s, ı→i, ö→o, ç→c
  String _normalizeTurkish(String text) {
    return text
        .replaceAll('ğ', 'g').replaceAll('Ğ', 'g')
        .replaceAll('ü', 'u').replaceAll('Ü', 'u')
        .replaceAll('ş', 's').replaceAll('Ş', 's')
        .replaceAll('ı', 'i').replaceAll('İ', 'i')
        .replaceAll('ö', 'o').replaceAll('Ö', 'o')
        .replaceAll('ç', 'c').replaceAll('Ç', 'c')
        .toLowerCase();
  }

  Future<void> _onCityChanged(String cityName) async {
    final province = _provinces.firstWhere((p) => p.name == cityName);
    setState(() {
      _selectedCity = cityName;
      _districts = province.districts;
      _selectedDistrict = _districts.isNotEmpty ? _districts.first : '';
    });
  }

  double? _selectedLat;
  double? _selectedLng;
  String? _selectedNeighborhood;
  String? _selectedStreet;
  String? _selectedFullAddress;

  int _selectedCondition = 0; // 0: Sıfır, 1: İkinci El
  int _selectedDelivery = 1; // 0: Elden, 1: Kargo, 2: Her İkisi
  String _selectedCategory = 'Elektronik';

  final List<String> _conditions = ['Sıfır', 'İkinci El'];
  final List<String> _deliveries = ['Elden Teslim', 'Kargo', 'Her İkisi'];
  final List<String> _categories = [
    'Elektronik', 'Mobilya', 'Beyaz Eşya', 'Mutfak', 'Tekstil',
  ];

  final List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(images.map((img) => File(img.path)));
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<void> _publishListing() async {
    if (_selectedLat == null || _selectedLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen haritadan ilan konumunu seçin.')),
      );
      return;
    }

    if (_titleController.text.trim().isEmpty ||
        _descController.text.trim().isEmpty ||
        _priceController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen tüm alanları doldurun.')),
      );
      return;
    }

    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('En az 1 fotoğraf eklemelisiniz.')),
      );
      return;
    }

    final user = ref.read(authStateProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Oturum açmanız gerekiyor.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(listingRepositoryProvider);
      
      // 1. Resimleri yükle
      final imageUrls = await repo.uploadImageFiles(_selectedImages);

      // 2. İlan nesnesi oluştur
      final newListing = ListingEntity(
        id: '', // Firestore oluşturacak
        sellerId: user.uid,
        sellerName: user.name,
        sellerPhone: user.phone,
        sellerPhotoUrl: user.photoUrl,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        price: double.tryParse(_priceController.text.trim()) ?? 0.0,
        category: _selectedCategory,
        city: _selectedCity,
        district: _selectedDistrict,
        neighborhood: _selectedNeighborhood,
        street: _selectedStreet,
        fullAddress: _selectedFullAddress,
        lat: _selectedLat!,
        lng: _selectedLng!,
        imageUrls: imageUrls,
        createdAt: DateTime.now(),
        isActive: true,
      );

      // 3. Veritabanına kaydet
      await repo.createListing(newListing);
      
      // 4. İlanları yenile
      ref.invalidate(filteredListingsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('İlanınız başarıyla yayınlandı!')),
        );
        Navigator.pop(context); // Önceki sayfaya dön
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Stack(
        children: [
          Column(
            children: [
              _CreateHeader(onPublish: _isLoading ? () {} : _publishListing),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PhotoUploadArea(
                        images: _selectedImages,
                        onPick: _pickImages,
                        onRemove: _removeImage,
                      ),
                      const SizedBox(height: 20),
                      _FormFields(
                        titleController: _titleController,
                        descController: _descController,
                        priceController: _priceController,
                        selectedNeighborhood: _selectedNeighborhood,
                        selectedStreet: _selectedStreet,
                        selectedFullAddress: _selectedFullAddress,
                        selectedCity: _selectedCity,
                        selectedDistrict: _selectedDistrict,
                        provinces: _provinces.map((p) => p.name).toList(),
                        districts: _districts,
                        selectedCondition: _selectedCondition,
                        selectedDelivery: _selectedDelivery,
                        selectedCategory: _selectedCategory,
                        conditions: _conditions,
                        deliveries: _deliveries,
                        categories: _categories,
                        onConditionChanged: (i) => setState(() => _selectedCondition = i),
                        onDeliveryChanged: (i) => setState(() => _selectedDelivery = i),
                        onCategoryChanged: (val) => setState(() => _selectedCategory = val),
                        onCityChanged: _onCityChanged,
                        onDistrictChanged: (val) => setState(() => _selectedDistrict = val),
                        onPickLocation: () async {
                           final result = await Navigator.push(
                             context,
                             MaterialPageRoute(
                               builder: (_) => MapPickerScreen(
                                 initialLat: _selectedLat,
                                 initialLng: _selectedLng,
                               ),
                             ),
                           );
                           if (result != null && result is MapPickerResult) {
                             // Haritadan gelen şehir için ilçe listesini güncelle
                             if (result.city.isNotEmpty && _provinces.isNotEmpty) {
                               final province = _provinces.firstWhere(
                                 (p) => p.name == result.city,
                                 orElse: () => _provinces.first,
                               );
                               _districts = province.districts;
                             }
                             setState(() {
                               _selectedLat = result.location.latitude;
                               _selectedLng = result.location.longitude;
                               _selectedCity = result.city.isNotEmpty ? result.city : _selectedCity;
                               // Geocoding'den gelen ilçeyi listede bul (Türkçe karakter normalize)
                               final matchedDistrict = result.district.isNotEmpty
                                   ? _districts.firstWhere(
                                       (d) => _normalizeTurkish(d) == _normalizeTurkish(result.district),
                                       orElse: () => _districts.isNotEmpty ? _districts.first : '',
                                     )
                                   : '';
                               _selectedDistrict = matchedDistrict.isNotEmpty ? matchedDistrict : _selectedDistrict;
                               _selectedNeighborhood = result.neighborhood;
                               _selectedStreet = result.street;
                               _selectedFullAddress = result.fullAddress;

                             });
                             if (context.mounted) {
                               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Konum ve adres başarıyla güncellendi.')));
                             }
                           }
                        },
                      ),
                      const SizedBox(height: 24),
                      _PublishButton(
                        onTap: _isLoading ? () {} : _publishListing,
                        isLoading: _isLoading,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.3),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────
class _CreateHeader extends StatelessWidget {
  final VoidCallback onPublish;
  const _CreateHeader({required this.onPublish});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.headerBg,
      padding: const EdgeInsets.fromLTRB(16, 52, 16, 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
          ),
          const Expanded(
            child: Text(
              'İlan Oluştur',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                fontFamily: 'PlusJakartaSans',
              ),
            ),
          ),
          GestureDetector(
            onTap: onPublish,
            child: const Text(
              'Yayınla',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Photo Upload ─────────────────────────────────────────
class _PhotoUploadArea extends StatelessWidget {
  final List<File> images;
  final VoidCallback onPick;
  final void Function(int) onRemove;

  const _PhotoUploadArea({
    required this.images,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (images.isNotEmpty)
          SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length + 1,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                if (index == images.length) {
                  return GestureDetector(
                    onTap: onPick,
                    child: Container(
                      width: 100,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary, width: 1),
                      ),
                      child: const Center(
                        child: Icon(Icons.add_a_photo, color: AppColors.primary),
                      ),
                    ),
                  );
                }
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        images[index],
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => onRemove(index),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, size: 16, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          )
        else
          GestureDetector(
            onTap: onPick,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.4),
                  width: 1.5,
                  style: BorderStyle.solid,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.photo_camera_outlined,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Fotoğraf Ekle',
                    style: TextStyle(
                      color: Color(0xFF1A1A2E),
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'En az 1 fotoğraf ekleyerek ilanınızı öne çıkarın.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Form Fields ──────────────────────────────────────────
class _FormFields extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController descController;
  final TextEditingController priceController;
  final String? selectedNeighborhood;
  final String? selectedStreet;
  final String? selectedFullAddress;
  final String selectedCity;
  final String selectedDistrict;
  final List<String> provinces;
  final List<String> districts;
  final int selectedCondition;
  final int selectedDelivery;
  final String selectedCategory;
  final List<String> conditions;
  final List<String> deliveries;
  final List<String> categories;
  final ValueChanged<int> onConditionChanged;
  final ValueChanged<int> onDeliveryChanged;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onCityChanged;
  final ValueChanged<String> onDistrictChanged;
  final VoidCallback onPickLocation;

  const _FormFields({
    required this.titleController,
    required this.descController,
    required this.priceController,
    this.selectedNeighborhood,
    this.selectedStreet,
    this.selectedFullAddress,
    required this.selectedCity,
    required this.selectedDistrict,
    required this.provinces,
    required this.districts,
    required this.selectedCondition,
    required this.selectedDelivery,
    required this.selectedCategory,
    required this.conditions,
    required this.deliveries,
    required this.categories,
    required this.onConditionChanged,
    required this.onDeliveryChanged,
    required this.onCategoryChanged,
    required this.onCityChanged,
    required this.onDistrictChanged,
    required this.onPickLocation,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FormInput(
          label: 'İLAN BAŞLIĞI',
          hint: 'Örn: iPhone 13 Pro Max Temiz',
          controller: titleController,
        ),
        const SizedBox(height: 16),
        _FormTextArea(
          label: 'AÇIKLAMA',
          hint: 'Ürünün durumu ve özellikleri hakkında bilgi verin...',
          controller: descController,
        ),
        const SizedBox(height: 16),
        // Kategori + Fiyat yan yana
        Row(
          children: [
            Expanded(
              child: _CategoryDropdown(
                label: 'KATEGORİ',
                value: selectedCategory,
                items: categories,
                onChanged: onCategoryChanged,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: _PriceInput(label: 'FİYAT', controller: priceController)),
          ],
        ),
        const SizedBox(height: 16),
        // Ürün durumu
        _ChipSelector(
          label: 'ÜRÜN DURUMU',
          items: conditions,
          selectedIndex: selectedCondition,
          onChanged: onConditionChanged,
        ),
        const SizedBox(height: 16),
        // Teslimat
        _ChipSelector(
          label: 'TESLİMAT SEÇENEĞİ',
          items: deliveries,
          selectedIndex: selectedDelivery,
          onChanged: onDeliveryChanged,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _CategoryDropdown(
                label: 'İL',
                value: selectedCity,
                items: provinces.isEmpty ? [selectedCity] : provinces,
                onChanged: onCityChanged,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _CategoryDropdown(
                label: 'İLÇE',
                value: selectedDistrict,
                items: districts.isEmpty ? [selectedDistrict] : districts,
                onChanged: onDistrictChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (selectedFullAddress != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.primaryBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    const Text('KONUM BİLGİSİ',
                      style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (selectedStreet != null)
                  Text(selectedStreet!, style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 14, fontWeight: FontWeight.w500)),
                if (selectedNeighborhood != null)
                  Text(selectedNeighborhood!, style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 14, fontWeight: FontWeight.w500)),
                Text(selectedFullAddress!,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border, style: BorderStyle.solid),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: AppColors.textHint),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Haritadan konum seçtiğinizde sokak ve mahalle bilgisi otomatik gelecektir.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        GestureDetector(
          onTap: onPickLocation,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.map_rounded, color: AppColors.primary),
                SizedBox(width: 8),
                Text('Haritadan İşaretle', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        )
      ],
    );
  }
}

// ─── Form Bileşenleri ─────────────────────────────────────

class _FormInput extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;

  const _FormInput({required this.label, required this.hint, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FormLabel(label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 15),
          decoration: _inputDecoration(hint),
        ),
      ],
    );
  }
}

class _FormTextArea extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;

  const _FormTextArea({required this.label, required this.hint, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FormLabel(label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: 4,
          style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 15),
          decoration: _inputDecoration(hint),
        ),
      ],
    );
  }
}

class _PriceInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  const _PriceInput({required this.label, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FormLabel(label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(
            color: Color(0xFF1A1A2E),
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          decoration: _inputDecoration('0.00').copyWith(
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 14, right: 6),
              child: Text(
                '₺',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 0),
          ),
        ),
      ],
    );
  }
}

class _CategoryDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const _CategoryDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FormLabel(label),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : (items.isNotEmpty ? items.first : null),
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.primary),
              style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 14),
              onChanged: (val) {
                if (val != null) onChanged(val);
              },
              items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChipSelector extends StatelessWidget {
  final String label;
  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _ChipSelector({
    required this.label,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FormLabel(label),
        const SizedBox(height: 8),
        Row(
          children: List.generate(
            items.length,
            (i) {
              final isSelected = i == selectedIndex;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < items.length - 1 ? 8 : 0),
                  child: GestureDetector(
                    onTap: () => onChanged(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 46,
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : Colors.transparent,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        items[i],
                        style: TextStyle(
                          color: isSelected ? Colors.white : AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FormLabel extends StatelessWidget {
  final String text;
  const _FormLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
      ),
    );
  }
}

InputDecoration _inputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
  );
}

// ─── Publish Button ───────────────────────────────────────
class _PublishButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isLoading;

  const _PublishButton({required this.onTap, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            else ...[
              const Text(
                'İlanı Yayınla',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.send, color: Colors.white, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}