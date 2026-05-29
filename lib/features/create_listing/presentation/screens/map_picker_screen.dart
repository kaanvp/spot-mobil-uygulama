// lib/features/create_listing/presentation/screens/map_picker_screen.dart

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_colors.dart';

class MapPickerResult {
  final LatLng location;
  final String city;
  final String district;
  final String? neighborhood;
  final String? street;
  final String? fullAddress;

  MapPickerResult({
    required this.location,
    required this.city,
    required this.district,
    this.neighborhood,
    this.street,
    this.fullAddress,
  });
}

class MapPickerScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;

  const MapPickerScreen({
    super.key,
    this.initialLat,
    this.initialLng,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  LatLng? _selectedLocation;
  final MapController _mapController = MapController();
  bool _isLoadingAddress = false;
  MapPickerResult? _lastResult;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialLat != null && widget.initialLng != null) {
      _selectedLocation = LatLng(widget.initialLat!, widget.initialLng!);
      _fetchAddress(_selectedLocation!);
    } else {
      _isLocating = true;
      _determinePosition();
    }
  }

  Future<void> _determinePosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied.');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied.');
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      );

      if (mounted) {
        setState(() {
          _selectedLocation = LatLng(position.latitude, position.longitude);
          _isLocating = false;
        });
        _fetchAddress(_selectedLocation!);
        
        // Safely move camera to detected location
        WidgetsBinding.instance.addPostFrameCallback((_) {
          try {
            _mapController.move(_selectedLocation!, 12);
          } catch (e) {
            debugPrint('Failed to move map controller: $e');
          }
        });
      }
    } catch (e) {
      debugPrint('Error determining position: $e. Falling back to Istanbul.');
      if (mounted) {
        setState(() {
          _selectedLocation = const LatLng(41.0082, 28.9784); // Istanbul fallback
          _isLocating = false;
        });
        _fetchAddress(_selectedLocation!);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          try {
            _mapController.move(_selectedLocation!, 12);
          } catch (err) {
            debugPrint('Failed to move fallback map controller: $err');
          }
        });
      }
    }
  }

  Future<void> _fetchAddress(LatLng location) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?format=json'
        '&lat=${location.latitude}'
        '&lon=${location.longitude}'
        '&accept-language=tr',
      );

      final response = await http
          .get(url, headers: {'User-Agent': 'com.example.spot_mobil_proje'})
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>? ?? {};
        final displayName = data['display_name'] as String? ?? '';

        final city = _addrPart(address, ['province', 'city', 'state']) ?? '';
        final district = _addrPart(address, ['county', 'district', 'town', 'municipality']) ?? '';
        final neighborhood = _addrPart(address, ['suburb', 'neighbourhood', 'quarter']) ?? '';
        final street = _addrPart(address, ['road', 'pedestrian', 'street', 'path']) ?? '';

        final addressParts = [street, neighborhood, district, city]
            .where((e) => e.isNotEmpty)
            .join(', ');

        if (mounted) {
          setState(() {
            _lastResult = MapPickerResult(
              location: location,
              city: city.isNotEmpty ? city : _coordFallback(location),
              district: district.isNotEmpty ? district : city.isNotEmpty ? city : _coordFallback(location),
              neighborhood: neighborhood.isNotEmpty ? neighborhood : null,
              street: street.isNotEmpty ? street : null,
              fullAddress: addressParts.isNotEmpty ? addressParts : displayName.isNotEmpty ? displayName : _coordFallback(location),
            );
          });
        }
      } else {
        _setFallbackResult(location);
      }
    } on TimeoutException {
      debugPrint("Nominatim timeout — using coordinate fallback");
      _setFallbackResult(location);
    } catch (e) {
      debugPrint("Nominatim error: $e — using coordinate fallback");
      _setFallbackResult(location);
    }
  }

  /// Anahtarları sırayla dener, ilk bulunanı döndürür.
  String? _addrPart(Map<String, dynamic> address, List<String> keys) {
    for (final key in keys) {
      final val = address[key] as String?;
      if (val != null && val.isNotEmpty) return val;
    }
    return null;
  }

  /// Nominatim başarısız olduğunda koordinatları adres olarak kullan.
  void _setFallbackResult(LatLng location) {
    if (!mounted) return;
    setState(() {
      _lastResult = MapPickerResult(
        location: location,
        city: _coordFallback(location),
        district: '',
        fullAddress: _coordFallback(location),
      );
    });
  }

  String _coordFallback(LatLng location) =>
      '${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}';

  void _onMapTapped(TapPosition tapPosition, LatLng location) {
    setState(() {
      _selectedLocation = location;
      _isLoadingAddress = true;
    });

    _fetchAddress(location).then((_) {
      if (mounted) {
        setState(() => _isLoadingAddress = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Haritada İşaretle',
          style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.headerBg,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_selectedLocation != null)
            TextButton(
              onPressed: _isLoadingAddress ? null : () {
                final result = _lastResult ?? MapPickerResult(
                  location: _selectedLocation!,
                  city: '${_selectedLocation!.latitude.toStringAsFixed(4)}, ${_selectedLocation!.longitude.toStringAsFixed(4)}',
                  district: '',
                );
                Navigator.pop(context, result);
              },
              child: _isLoadingAddress 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Seç', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
        ],
      ),
      body: _isLocating
          ? Container(
              color: Colors.white,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 16),
                    Text(
                      'Mevcut konumunuz alınıyor...',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            )
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _selectedLocation ?? const LatLng(41.0082, 28.9784),
                    initialZoom: 12,
                    onTap: _onMapTapped,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.spot_mobil_proje',
                    ),
                    if (_selectedLocation != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _selectedLocation!,
                            width: 80,
                            height: 80,
                            child: const Icon(
                              Icons.location_on,
                              color: AppColors.primary,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                Positioned(
                  bottom: 24,
                  left: 24,
                  right: 24,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isLoadingAddress)
                          const Text('Adres alınıyor...', style: TextStyle(color: AppColors.textSecondary))
                        else if (_lastResult != null)
                          Text(
                            _lastResult!.fullAddress ?? 'Konum seçildi',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w500),
                          )
                        else
                          const Text(
                            'Harita üzerinde ilanınızın konumunu seçmek için dokunun.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
 
