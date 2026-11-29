
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/air_quality.dart';

class AirQualityService {

  // Mencari koordinat berdasarkan nama kota
  static Future<AirQuality> fetchByCity(String city) async {

    // 1. GEOCODING API
    final geoUrl = Uri.https(
        'geocoding-api.open-meteo.com',
        '/v1/search',
        {
            'name': city,
            'count': '1',
            'language': 'id',
        },
    );

    final geoResponse = await http.get(geoUrl);

    if (geoResponse.statusCode != 200) {
      throw Exception('Gagal mencari kota.');
    }

    final geoData = jsonDecode(geoResponse.body);

    final results = geoData['results'];

    if (results == null || results.isEmpty) {
      throw Exception('Kota tidak ditemukan.');
    }

    final location = results[0];

    final latitude = location['latitude'];
    final longitude = location['longitude'];

    final cityName = location['name'];
    final country = location['country'] ?? 'Indonesia';

    // 2. AIR QUALITY API
    final airUrl = Uri.https(
      'air-quality-api.open-meteo.com',
      '/v1/air-quality',
      {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'current':
            'us_aqi,pm2_5,pm10,carbon_monoxide,'
            'nitrogen_dioxide,sulphur_dioxide,ozone',
        'timezone': 'auto',
      },
    );

    final airResponse = await http.get(airUrl);

    if (airResponse.statusCode != 200) {
      throw Exception('Gagal mengambil data kualitas udara.');
    }

    final airData = jsonDecode(airResponse.body);

    return AirQuality.fromJson(
      airData,
      cityName,
      country,
    );
  }

  // 3. LOCAL STORAGE
  static Future<void> saveLastCity(String city) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('last_city', city);
  }

  // Mengambil kota terakhir yang disimpan
  static Future<String?> getLastCity() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString('last_city');
  }
}