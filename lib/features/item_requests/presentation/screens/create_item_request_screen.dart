// lib/features/item_requests/presentation/screens/create_item_request_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/item_request_entity.dart';
import '../providers/item_requests_provider.dart';
import '../../../create_listing/presentation/screens/map_picker_screen.dart';
import '../../../../core/services/location_service.dart';

class CreateItemRequestScreen extends ConsumerStatefulWidget {
  const CreateItemRequestScreen({super.key});

  @override
  ConsumerState<CreateItemRequestScreen> createState() => _CreateItemRequestScreenState();
}

class _CreateItemRequestScreenState extends ConsumerState<CreateItemRequestScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _budgetController = TextEditingController();

  String _selectedCategory = 'Mobilya';
  final List<String> _categories = ['Mobilya', 'Elektronik', 'Beyaz Eşya', 'Mutfak', 'Tekstil'];

  String _selectedCity = 'Yükleniyor...';
  String _selectedDistrict = 'Yükleniyor...';
  final _locationService = LocationService();
  List<TurkeyLocation> _provinces = [];
  List<String> _districts = [];

  double? _selectedLat;
  double? _selectedLng;
  String? _selectedNeighborhood;

  double _radiusKm = 10.0;
  bool _isLoading = false;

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

  Future<void> _publishRequest() async {
    if (_selectedLat == null || _selectedLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen haritadan bir arama bölgesi seçin.')));
      return;
    }

    if (_titleController.text.trim().isEmpty || _descController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Başlık ve açıklama zorunludur.')));
      return;
    }

    final user = ref.read(authStateProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Oturum açmanız gerekiyor.')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(itemRequestRepositoryProvider);
      
      final budget = double.tryParse(_budgetController.text);

      final newRequest = ItemRequestEntity(
        id: '',
        requesterId: user.uid,
        requesterName: user.name,
        requesterPhotoUrl: user.photoUrl,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        category: _selectedCategory,
        maxBudget: budget,
        city: _selectedCity,
        district: _selectedDistrict,
        neighborhood: _selectedNeighborhood,
        lat: _selectedLat!,
        lng: _selectedLng!,
        radiusKm: _radiusKm,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 7)),
        isActive: true,
      );

      await repo.createRequest(newRequest);
      ref.invalidate(filteredRequestsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Talebiniz yayınlandı! Yakındaki satıcılara bildirim gönderildi.')));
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
    _budgetController.dispose();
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
              _CreateHeader(onPublish: _isLoading ? () {} : _publishRequest),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: const Color(0xFF4A90D9).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF4A90D9).withValues(alpha: 0.3))),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline, color: Color(0xFF4A90D9)),
                            SizedBox(width: 12),
                            Expanded(child: Text('Talebiniz, seçtiğiniz konumdaki satıcılara bildirim olarak gönderilecektir.', style: TextStyle(color: Color(0xFF4A90D9), fontSize: 13))),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text('Talep Detayları', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      const SizedBox(height: 12),
                      _buildTextField('Örn: Arçelik A++ Çamaşır Makinesi', _titleController, label: 'Ne Arıyorsunuz?'),
                      const SizedBox(height: 16),
                      _buildDropdown('Kategori', _selectedCategory, _categories, (val) => setState(() => _selectedCategory = val)),
                      const SizedBox(height: 16),
                      _buildTextField('Durumu, marka tercihi, vb.', _descController, label: 'Açıklama', maxLines: 4),
                      const SizedBox(height: 16),
                      _buildTextField('Örn: 5000', _budgetController, label: 'Bütçe Üst Limiti (₺) - İsteğe Bağlı', isNumber: true),
                      const SizedBox(height: 24),
                      const Text('Arama Bölgesi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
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
                             });
                           }
                        },
                        icon: const Icon(Icons.map, color: Colors.white),
                        label: const Text('Merkez Konumu Seç', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, minimumSize: const Size(double.infinity, 48)),
                      ),
                      const SizedBox(height: 24),
                      Text('Arama Yarıçapı: ${_radiusKm.toInt()} km', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      Slider(
                        value: _radiusKm,
                        min: 1, max: 50, divisions: 49,
                        activeColor: const Color(0xFF4A90D9),
                        label: '${_radiusKm.toInt()} km',
                        onChanged: (val) => setState(() => _radiusKm = val),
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

  Widget _buildTextField(String hint, TextEditingController controller, {String? label, bool isNumber = false, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
        ],
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          maxLines: maxLines,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF4A90D9))),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border), color: Colors.white),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : (items.isNotEmpty ? items.first : null),
              isExpanded: true,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
              onChanged: (val) { if (val != null) onChanged(val); },
              items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
            ),
          ),
        ),
      ],
    );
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
          const Expanded(child: Text('Talep Oluştur', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700))),
          GestureDetector(onTap: onPublish, child: const Text('Yayınla', style: TextStyle(color: Color(0xFF4A90D9), fontSize: 15, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}
