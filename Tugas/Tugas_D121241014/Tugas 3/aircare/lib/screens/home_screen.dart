
import 'package:flutter/material.dart';

import '../models/air_quality.dart';
import '../services/air_quality_service.dart';
import '../widgets/aqi_card.dart';
import '../widgets/pollutant_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  final TextEditingController _controller =
      TextEditingController();

  late Future<AirQuality> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadInitialData();
  }

  // Mengambil kota terakhir ketika aplikasi dibuka
  Future<AirQuality> _loadInitialData() async {
    final savedCity =
        await AirQualityService.getLastCity();

    final city = savedCity ?? 'Makassar';

    _controller.text = city;

    return AirQualityService.fetchByCity(city);
  }

  // Mencari kota dan menyimpan pencarian terakhir
  void _searchCity(String city) {
    if (city.trim().isEmpty) return;

    setState(() {
      _future = _searchAndFetch(city.trim());
    });
  }

  Future<AirQuality> _searchAndFetch(String city) async {
    await AirQualityService.saveLastCity(city);

    return AirQualityService.fetchByCity(city);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6F9),

      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F6F9),
        elevation: 0,
        title: const Row(
          children: [
            Icon(
              Icons.air,
              color: Color(0xFF1685A5),
              size: 30,
            ),
            SizedBox(width: 10),
            Text(
              'AirCare',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF173B50),
              ),
            ),
          ],
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              const Text(
                'Check Air Quality',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF173B50),
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Find out the air quality in your city.',
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 20),

              // SEARCH BAR
              TextField(
                controller: _controller,
                onSubmitted: _searchCity,
                decoration: InputDecoration(
                  hintText: 'Enter city name...',
                  prefixIcon: const Icon(Icons.search),

                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () {
                      _searchCity(_controller.text);
                    },
                  ),

                  filled: true,
                  fillColor: Colors.white,

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // FUTURE BUILDER
              FutureBuilder<AirQuality>(
                future: _future,

                builder: (context, snapshot) {

                  // LOADING STATE
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Column(
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 15),
                            Text('Loading air quality data...'),
                          ],
                        ),
                      ),
                    );
                  }

                  // ERROR STATE
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(30),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.cloud_off,
                              size: 60,
                              color: Colors.redAccent,
                            ),

                            const SizedBox(height: 15),

                            const Text(
                              'Oops! Something went wrong.',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              snapshot.error.toString(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.grey,
                              ),
                            ),

                            const SizedBox(height: 15),

                            ElevatedButton(
                              onPressed: () {
                                _searchCity(_controller.text);
                              },
                              child: const Text('Try Again'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  // SUCCESS STATE
                  if (snapshot.hasData) {

                    final data = snapshot.data!;

                    return Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [

                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: Color(0xFF1685A5),
                            ),

                            const SizedBox(width: 5),

                            Expanded(
                              child: Text(
                                '${data.city}, ${data.country}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // AQI CARD
                        AqiCard(aqi: data.aqi),

                        const SizedBox(height: 28),

                        const Text(
                          'Air Pollutants',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF173B50),
                          ),
                        ),

                        const SizedBox(height: 15),

                        // POLLUTANT GRID
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics:
                              const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.15,

                          children: [

                            PollutantCard(
                              title: 'PM2.5',
                              value: data.pm25,
                              unit: 'µg/m³',
                              icon: Icons.blur_on,
                            ),

                            PollutantCard(
                              title: 'PM10',
                              value: data.pm10,
                              unit: 'µg/m³',
                              icon: Icons.cloud,
                            ),

                            PollutantCard(
                              title: 'CO',
                              value: data.co,
                              unit: 'µg/m³',
                              icon: Icons.air,
                            ),

                            PollutantCard(
                              title: 'NO₂',
                              value: data.no2,
                              unit: 'µg/m³',
                              icon: Icons.science,
                            ),

                            PollutantCard(
                              title: 'SO₂',
                              value: data.so2,
                              unit: 'µg/m³',
                              icon: Icons.grain,
                            ),

                            PollutantCard(
                              title: 'O₃',
                              value: data.o3,
                              unit: 'µg/m³',
                              icon: Icons.wb_sunny,
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // LAST SEARCHED CITY
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(16),
                          ),

                          child: Row(
                            children: [
                              const Icon(
                                Icons.history,
                                color: Color(0xFF1685A5),
                              ),

                              const SizedBox(width: 12),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Last Searched City',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),

                                    Text(
                                      data.city,
                                      style: const TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        Text(
                          'Updated: ${data.time}',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        ),

                        const SizedBox(height: 8),

                        const Text(
                          'Data provided by Open-Meteo.',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    );
                  }

                  return const SizedBox();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}