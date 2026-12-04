import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/air_quality.dart';

const String apiToken = 'ISI_TOKEN_KAMU';

Future<AirQuality> fetchAirQuality(String city) async {
  final url = Uri.parse('https://api.waqi.info/feed/$city/?token=$apiToken');
  final response = await http.get(url).timeout(const Duration(seconds: 10));

  if (response.statusCode != 200) {
    throw Exception('Gagal terhubung ke server (${response.statusCode})');
  }

  final json = jsonDecode(response.body);
  if (json['status'] != 'ok') {
    throw Exception('Kota "$city" tidak ditemukan');
  }

  return AirQuality.fromJson(json);
}