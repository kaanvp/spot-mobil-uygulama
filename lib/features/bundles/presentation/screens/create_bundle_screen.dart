// lib/features/bundles/presentation/screens/create_bundle_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/bundle_entity.dart';
import '../providers/bundles_provider.dart';
import '../../../create_listing/presentation/screens/map_picker_screen.dart';
import '../../../../core/services/location_service.dart';

class CreateBundleScreen extends ConsumerStatefulWidget {
  const CreateBundleScreen({super.key});

  @override
  ConsumerState<CreateBundleScreen> createState() => _CreateBundleScreenState();
}

class _CreateBundleScreenState extends ConsumerState<CreateBundleScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _totalPriceController = TextEditingController();

  final List<_BundleItemForm> _items = [];
  final ImagePicker _picker = ImagePicker();

  String _selectedCity = 'Yükleniyor...';
  String _selectedDistrict = 'Yükleniyor...';
  final _locationService = LocationService();
  List<TurkeyLocation> _provinces = [];
  List<String> _districts = [];

  double? _selectedLat;
  double? _selectedLng;
  String? _selectedNeighborhood;
  String? _selectedFullAddress;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadInitialLocation();
    _addNewItem(); // İlk ürünü otomatik ekle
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
            final province = _provinces.firstWhere((p) => p.name == _selectedCity, orElse: () => _provinces.first);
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

  String _normalizeTurkish(String text) {
    return text.replaceAll('ğ', 'g').replaceAll('Ğ', 'g')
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

  void _addNewItem() {
    setState(() {
      _items.add(_BundleItemForm());
    });
  }

  void _removeItem(int index) {
    if (_items.length > 1) {
      setState(() {
        _items.removeAt(index);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pakette en az 1 ürün olmalıdır.')));
    }
  }

  Future<void> _pickImagesForItem(int index) async {
    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() {
        _items[index].images.addAll(images.map((img) => File(img.path)));
      });
    }
  }

  void _removeImageFromItem(int itemIndex, int imageIndex) {
    setState(() {
      _items[itemIndex].images.removeAt(imageIndex);
    });
  }

  double get _calculatedOriginalPrice {
    double total = 0;
    for (var item in _items) {
      total += double.tryParse(item.priceController.text) ?? 0.0;
    }
    return total;
  }

  Future<void> _publishBundle() async {
    if (_selectedLat == null || _selectedLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen haritadan paket konumunu seçin.')));
      return;
    }

    if (_titleController.text.trim().isEmpty || _descController.text.trim().isEmpty || _totalPriceController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Paket başlığı, açıklaması ve fiyatı zorunludur.')));
      return;
    }

    for (var i = 0; i < _items.length; i++) {
      if (_items[i].titleController.text.trim().isEmpty || _items[i].priceController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ürün ${i + 1} için başlık ve fiyat eksik.')));
        return;
      }
      if (_items[i].images.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ürün ${i + 1} için en az 1 fotoğraf eklemelisiniz.')));
        return;
      }
    }

    final user = ref.read(authStateProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Oturum açmanız gerekiyor.')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(bundleRepositoryProvider);
      
      final List<BundleItemEntity> bundleItems = [];
      final List<List<File>> itemsImages = [];

      for (var form in _items) {
        bundleItems.add(BundleItemEntity(
          id: '', // repo atayacak
          title: form.titleController.text.trim(),
          category: form.selectedCategory,
          price: double.tryParse(form.priceController.text) ?? 0.0,
          description: form.descController.text.trim(),
          imageUrls: [], // repo yükleyecek
        ));
        itemsImages.add(form.images);
      }

      final newBundle = BundleEntity(
        id: '',
        sellerId: user.uid,
        sellerName: user.name,
        sellerPhone: user.phone,
        sellerPhotoUrl: user.photoUrl,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        totalPrice: double.tryParse(_totalPriceController.text) ?? 0.0,
        originalPrice: _calculatedOriginalPrice,
        city: _selectedCity,
        district: _selectedDistrict,
        neighborhood: _selectedNeighborhood,
        fullAddress: _selectedFullAddress,
        lat: _selectedLat!,
        lng: _selectedLng!,
        items: bundleItems,
        createdAt: DateTime.now(),
        isActive: true,
      );

      await repo.createBundle(newBundle, itemsImages);
      ref.invalidate(filteredBundlesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Taşınma paketiniz yayınlandı!')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _totalPriceController.dispose();
    for (var item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Stack(
        children: [
          Column(
            children: [
              _CreateHeader(onPublish: _isLoading ? () {} : _publishBundle),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Paket Bilgileri', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      const SizedBox(height: 12),
                      _buildTextField('Paket Başlığı (Örn: 3+1 Öğrenci Evi Tasfiyesi)', _titleController),
                      const SizedBox(height: 12),
                      _buildTextField('Genel Açıklama', _descController, maxLines: 3),
                      const SizedBox(height: 24),
                      const Text('Paket İçeriği', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      const SizedBox(height: 12),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          return _buildItemCard(index);
                        },
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: _addNewItem,
                          icon: const Icon(Icons.add),
                          label: const Text('Yeni Ürün Ekle'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text('Fiyatlandırma', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Ürünlerin Toplam Değeri:', style: TextStyle(color: AppColors.textSecondary)),
                                Text('₺${_calculatedOriginalPrice.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, decoration: TextDecoration.lineThrough, color: AppColors.textHint)),
                              ],
                            ),
                            const Divider(height: 24),
                            _buildTextField('Paket İndirimli Fiyatı (₺)', _totalPriceController, isNumber: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text('Konum', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _buildDropdown('İl', _selectedCity, _provinces.isEmpty ? [_selectedCity] : _provinces.map((e) => e.name).toList(), _onCityChanged)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildDropdown('İlçe', _selectedDistrict, _districts.isEmpty ? [_selectedDistrict] : _districts, (val) => setState(() => _selectedDistrict = val))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () async {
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
                             if (result.city.isNotEmpty && _provinces.isNotEmpty) {
                               final province = _provinces.firstWhere((p) => p.name == result.city, orElse: () => _provinces.first);
                               _districts = province.districts;
                             }
                             setState(() {
                               _selectedLat = result.location.latitude;
                               _selectedLng = result.location.longitude;
                               _selectedCity = result.city.isNotEmpty ? result.city : _selectedCity;
                               final matchedDistrict = result.district.isNotEmpty
                                   ? _districts.firstWhere((d) => _normalizeTurkish(d) == _normalizeTurkish(result.district), orElse: () => _districts.isNotEmpty ? _districts.first : '')
                                   : '';
                               _selectedDistrict = matchedDistrict.isNotEmpty ? matchedDistrict : _selectedDistrict;
                               _selectedNeighborhood = result.neighborhood;
                               _selectedFullAddress = result.fullAddress;
                             });
                           }
                        },
                        icon: const Icon(Icons.map, color: Colors.white),
                        label: const Text('Haritadan Seç', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          minimumSize: const Size(double.infinity, 48),
                        ),
                      ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_isLoading)
            Container(color: Colors.black.withValues(alpha: 0.3), child: const Center(child: CircularProgressIndicator())),
        ],
      ),
    );
  }

  Widget _buildItemCard(int index) {
    final item = _items[index];
    final categories = ['Mobilya', 'Elektronik', 'Beyaz Eşya', 'Mutfak', 'Tekstil'];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ürün ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
              IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.error), onPressed: () => _removeItem(index)),
            ],
          ),
          const SizedBox(height: 8),
          _buildTextField('Ürün Adı', item.titleController),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildDropdown('Kategori', item.selectedCategory, categories, (val) => setState(() => item.selectedCategory = val))),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTextField('Fiyat (₺)', item.priceController, isNumber: true, onChanged: (_) => setState((){})),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildTextField('Kısa Açıklama', item.descController),
          const SizedBox(height: 12),
          const Text('Fotoğraflar', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          SizedBox(
            height: 80,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: item.images.length + 1,
              separatorBuilder: (context, _) => const SizedBox(width: 8),
              itemBuilder: (context, imgIndex) {
                if (imgIndex == item.images.length) {
                  return GestureDetector(
                    onTap: () => _pickImagesForItem(index),
                    child: Container(
                      width: 80,
                      decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.border)),
                      child: const Icon(Icons.add_a_photo, color: AppColors.textHint),
                    ),
                  );
                }
                return Stack(
                  children: [
                    ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(item.images[imgIndex], width: 80, height: 80, fit: BoxFit.cover)),
                    Positioned(
                      top: 4, right: 4,
                      child: GestureDetector(
                        onTap: () => _removeImageFromItem(index, imgIndex),
                        child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.close, size: 12, color: Colors.white)),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String hint, TextEditingController controller, {bool isNumber = false, int maxLines = 1, void Function(String)? onChanged}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      maxLines: maxLines,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primary)),
      ),
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, ValueChanged<String> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : (items.isNotEmpty ? items.first : null),
          isExpanded: true,
          hint: Text(label),
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
          onChanged: (val) { if (val != null) onChanged(val); },
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
        ),
      ),
    );
  }
}

class _BundleItemForm {
  final titleController = TextEditingController();
  final priceController = TextEditingController();
  final descController = TextEditingController();
  String selectedCategory = 'Mobilya';
  List<File> images = [];

  void dispose() {
    titleController.dispose();
    priceController.dispose();
    descController.dispose();
  }
}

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
          GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white, size: 24)),
          const Expanded(child: Text('Paket Oluştur', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700))),
          GestureDetector(onTap: onPublish, child: const Text('Yayınla', style: TextStyle(color: AppColors.warning, fontSize: 15, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}
