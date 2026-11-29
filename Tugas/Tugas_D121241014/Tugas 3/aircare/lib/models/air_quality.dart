
class AirQuality {
  final String city;
  final String country;
  final String time;

  final int aqi;

  final double pm25;
  final double pm10;
  final double co;
  final double no2;
  final double so2;
  final double o3;

  AirQuality({
    required this.city,
    required this.country,
    required this.time,
    required this.aqi,
    required this.pm25,
    required this.pm10,
    required this.co,
    required this.no2,
    required this.so2,
    required this.o3,
  });

  factory AirQuality.fromJson(
    Map<String, dynamic> json,
    String city,
    String country,
  ) {
    final current = json['current'];

    double readValue(String key) {
      return (current[key] as num?)?.toDouble() ?? 0.0;
    }

    return AirQuality(
      city: city,
      country: country,
      time: current['time'] ?? '',
      aqi: (current['us_aqi'] as num?)?.toInt() ?? 0,
      pm25: readValue('pm2_5'),
      pm10: readValue('pm10'),
      co: readValue('carbon_monoxide'),
      no2: readValue('nitrogen_dioxide'),
      so2: readValue('sulphur_dioxide'),
      o3: readValue('ozone'),
    );
  }
}