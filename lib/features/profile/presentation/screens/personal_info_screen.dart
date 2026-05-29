// lib/features/profile/presentation/screens/personal_info_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/location_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../create_listing/presentation/screens/map_picker_screen.dart';
import '../../../listings/presentation/providers/listings_provider.dart';

class PersonalInfoScreen extends ConsumerStatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  ConsumerState<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends ConsumerState<PersonalInfoScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  final _locationService = LocationService();
  List<TurkeyLocation> _provinces = [];
  List<String> _districts = [];
  String _selectedCity = '';
  String _selectedDistrict = '';
  double? _selectedLat;
  double? _selectedLng;
  String? _selectedFullAddress;
  bool _isSaving = false;
  bool _isLoaded = false;

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _loadData();
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1000, // Çok büyük dosyaları küçültelim
      );
      
      if (image == null) return;

      if (!mounted) return;
      final user = ref.read(authStateProvider).value;
      if (user == null) {
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kullanıcı oturumu bulunamadı.')));
         return;
      }

      setState(() => _isSaving = true);
      debugPrint('Profil fotoğrafı seçildi: ${image.path}');

      final repo = ref.read(listingRepositoryProvider);
      
      // 1. ImgBB üzerine yükle
      debugPrint('ImgBB yüklemesi başlatılıyor...');
      final urls = await repo.uploadImageFiles([File(image.path)]);
      
      if (urls.isNotEmpty) {
        final newPhotoUrl = urls.first;
        debugPrint('Yükleme başarılı. URL: $newPhotoUrl');

        // 2. Firebase üzerinde profil fotoğrafını güncelle
        await ref.read(authNotifierProvider.notifier).updateProfile(
          uid: user.uid,
          photoUrl: newPhotoUrl,
        );
        
        // 3. Veriyi zorla yenile (Stream normalde yapar ama garantiye alalım)
        ref.invalidate(authStateProvider);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profil fotoğrafınız başarıyla güncellendi.'),
              backgroundColor: AppColors.primary,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        throw Exception('Resim servisi URL döndürmedi.');
      }
    } catch (e) {
      debugPrint('Profil fotoğrafı yükleme hatası: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: Görsel yüklenemedi. Lütfen tekrar deneyin. ($e)'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _loadData() async {
    final provinces = await _locationService.getAllProvinces();
    final user = ref.read(authStateProvider).value;
    if (!mounted) return;

    _nameController.text = user?.name ?? '';
    _phoneController.text = user?.phone ?? '';
    _selectedFullAddress = user?.fullAddress;
    _selectedCity = user?.city ?? '';
    _selectedDistrict = user?.district ?? '';
    _selectedLat = user?.lat;
    _selectedLng = user?.lng;
    _selectedFullAddress = user?.fullAddress;

    if (provinces.isNotEmpty) {
      _provinces = provinces;
      if (_selectedCity.isNotEmpty) {
        final province = provinces.firstWhere(
          (p) => p.name == _selectedCity,
          orElse: () => provinces.first,
        );
        _districts = province.districts;
        if (_districts.isEmpty && province.districts.isNotEmpty) {
          _districts = province.districts;
        }
      } else {
        _selectedCity = provinces.first.name;
        _districts = provinces.first.districts;
      }
      if (_selectedDistrict.isEmpty && _districts.isNotEmpty) {
        _selectedDistrict = _districts.first;
      }
    }

    setState(() => _isLoaded = true);
  }

  Future<void> _onCityChanged(String cityName) async {
    final province = _provinces.firstWhere((p) => p.name == cityName);
    setState(() {
      _selectedCity = cityName;
      _districts = province.districts;
      _selectedDistrict = _districts.isNotEmpty ? _districts.first : '';
    });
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

  Future<void> _saveProfile() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    setState(() => _isSaving = true);

    try {
      await ref.read(authNotifierProvider.notifier).updateProfile(
        uid: user.uid,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        city: _selectedCity,
        district: _selectedDistrict,
        fullAddress: _selectedFullAddress,
        lat: _selectedLat,
        lng: _selectedLng,
      );

      // Provider'ı yenile ki UI güncellensin
      ref.invalidate(authStateProvider);

      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bilgileriniz başarıyla güncellendi.'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    }
  }

  Future<void> _pickLocation() async {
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
        // Geocoding'den gelen ilçeyi listede Türkçe karakter normalize ederek ara
        final matchedDistrict = result.district.isNotEmpty
            ? _districts.firstWhere(
                (d) => _normalizeTurkish(d) == _normalizeTurkish(result.district),
                orElse: () => _districts.isNotEmpty ? _districts.first : '',
              )
            : '';
        _selectedDistrict = matchedDistrict.isNotEmpty ? matchedDistrict : _selectedDistrict;
        _selectedFullAddress = result.fullAddress;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Konum ve adres seçildi.')),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: const Text(
          'Kişisel Bilgiler',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.headerBg,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: user == null || !_isLoaded
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  Center(
                    child: InkWell(
                      onTap: _isSaving ? null : _pickAndUploadImage,
                      borderRadius: BorderRadius.circular(50),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: user.photoUrl != null && user.photoUrl!.isNotEmpty
                                  ? Image.network(
                                      user.photoUrl!,
                                      fit: BoxFit.cover,
                                      loadingBuilder: (context, child, loadingProgress) {
                                        if (loadingProgress == null) return child;
                                        return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                                      },
                                      errorBuilder: (context, error, stackTrace) =>
                                          const Icon(Icons.person, size: 50, color: Colors.white),
                                    )
                                  : const Icon(Icons.person, size: 50, color: AppColors.textHint),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
                            ),
                          ),
                          if (_isSaving)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 3,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // ── Temel Bilgiler ──────────────────────────
                  _SectionTitle('Temel Bilgiler'),
                  const SizedBox(height: 14),
                  _EditableField(label: 'Ad Soyad', controller: _nameController),
                  const SizedBox(height: 14),
                  _ReadOnlyField(label: 'E-posta Adresi', value: user.email),
                  const SizedBox(height: 14),
                  _EditableField(
                    label: 'Telefon Numarası',
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                  ),

                  const SizedBox(height: 28),

                  // ── Konum Bilgileri ─────────────────────────
                  _SectionTitle('Konum Bilgileri'),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(child: _CityDropdown(
                        label: 'İl',
                        value: _selectedCity,
                        items: _provinces.isEmpty ? [_selectedCity] : _provinces.map((p) => p.name).toList(),
                        onChanged: _onCityChanged,
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: _CityDropdown(
                        label: 'İlçe',
                        value: _selectedDistrict,
                        items: _districts.isEmpty ? [_selectedDistrict] : _districts,
                        onChanged: (val) => setState(() => _selectedDistrict = val),
                      )),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (_selectedFullAddress != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.location_on, size: 16, color: AppColors.primary),
                              SizedBox(width: 6),
                              Text('KONUM BİLGİSİ',
                                style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(_selectedFullAddress!,
                            style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, size: 16, color: AppColors.textHint),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text('Haritadan konum seçtiğinizde adres bilgisi otomatik gelecektir.',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: _pickLocation,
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
                        children: [
                          const Icon(Icons.map_rounded, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _selectedFullAddress ?? 'Haritadan konum seçin',
                              style: TextStyle(
                                color: _selectedFullAddress != null
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text(
                              'Değişiklikleri Kaydet',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF1A1A2E),
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _EditableField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  const _EditableField({
    required this.label,
    required this.controller,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 15),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  final String label;
  final String value;
  const _ReadOnlyField({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          value.isNotEmpty ? value : '-',
          style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class _CityDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const _CityDropdown({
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
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : null,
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
