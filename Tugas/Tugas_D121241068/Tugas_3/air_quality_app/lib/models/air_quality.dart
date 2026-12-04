class AirQuality {
  final String city;
  final int aqi;
  final String dominantPollutant;

  AirQuality({
    required this.city,
    required this.aqi,
    required this.dominantPollutant,
  });

  // Mengubah JSON dari API menjadi objek AirQuality
  factory AirQuality.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    return AirQuality(
      city: data['city']['name'],
      aqi: data['aqi'] is int ? data['aqi'] : int.tryParse('${data['aqi']}') ?? 0,
      dominantPollutant: data['dominentpol'] ?? '-',
    );
  }
}