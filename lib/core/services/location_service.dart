// lib/core/services/location_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;

class TurkeyLocation {
  final int id;
  final String name;
  final List<String> districts;

  TurkeyLocation({required this.id, required this.name, required this.districts});

  factory TurkeyLocation.fromJson(Map<String, dynamic> json) {
    return TurkeyLocation(
      id: json['id'] as int,
      name: json['name'] as String,
      districts: (json['districts'] as List)
          .map((d) => d['name'] as String)
          .toList(),
    );
  }
}

class LocationService {
  static const String _baseUrl = 'https://turkiyeapi.dev/api/v1';

  Future<List<TurkeyLocation>> getAllProvinces() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/provinces?sort=name'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List provinces = data['data'];
        return provinces.map((p) => TurkeyLocation.fromJson(p)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<String>> getDistrictsByProvinceId(int provinceId) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/provinces/$provinceId'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List districts = data['data']['districts'];
        return districts.map((d) => d['name'] as String).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}
