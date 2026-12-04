import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/air_quality.dart';
import 'services/air_quality_service.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Air Quality App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      home: const AirQualityPage(),
    );
  }
}

class AirQualityPage extends StatefulWidget {
  const AirQualityPage({super.key});

  @override
  State<AirQualityPage> createState() => _AirQualityPageState();
}

class _AirQualityPageState extends State<AirQualityPage> {
  final _controller = TextEditingController();
  Future<AirQuality>? _future;

  @override
  void initState() {
    super.initState();
    _loadLastCity();
  }

  // Baca kota terakhir dari penyimpanan lokal
  Future<void> _loadLastCity() async {
    final prefs = await SharedPreferences.getInstance();
    final lastCity = prefs.getString('last_city') ?? 'jakarta';
    _controller.text = lastCity;
    _search(lastCity, save: false);
  }

  // Simpan kota terakhir ke penyimpanan lokal
  Future<void> _saveLastCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_city', city);
  }

  void _search(String city, {bool save = true}) {
    city = city.trim();
    if (city.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _future = fetchAirQuality(city));
    if (save) _saveLastCity(city);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                const Row(
                  children: [
                    Icon(Icons.air, color: Color(0xFF29B6F6), size: 36),
                    SizedBox(width: 10),
                    Text(
                      'Air Quality App',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Cek kualitas udara di kotamu',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 20),

                // Kolom pencarian
                TextField(
                  controller: _controller,
                  style: const TextStyle(color: Colors.white),
                  textInputAction: TextInputAction.search,
                  onSubmitted: _search,
                  decoration: InputDecoration(
                    hintText: 'Cari kota (mis. makassar)',
                    hintStyle: const TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.12),
                    prefixIcon:
                    const Icon(Icons.location_city, color: Colors.white70),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search, color: Colors.white),
                      onPressed: () => _search(_controller.text),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Hasil
                Expanded(
                  child: _future == null
                      ? const SizedBox()
                      : FutureBuilder<AirQuality>(
                    future: _future,
                    builder: (context, snapshot) {
                      // LOADING
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(
                                  color: Colors.white),
                              SizedBox(height: 16),
                              Text('Mengambil data...',
                                  style:
                                  TextStyle(color: Colors.white70)),
                            ],
                          ),
                        );
                      }
                      // ERROR
                      if (snapshot.hasError) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.cloud_off,
                                  size: 56, color: Colors.white54),
                              const SizedBox(height: 12),
                              Text(
                                snapshot.error
                                    .toString()
                                    .replaceFirst('Exception: ', ''),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 16),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: () => _search(
                                    _controller.text,
                                    save: false),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        );
                      }
                      // SUCCESS
                      return SingleChildScrollView(
                        child: ResultCard(data: snapshot.data!),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ===== Kartu hasil =====
class ResultCard extends StatelessWidget {
  final AirQuality data;
  const ResultCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final cat = aqiCategory(data.aqi);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Nama kota
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.place, size: 20, color: Colors.black54),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  data.city,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Lingkaran AQI
          Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [cat.color.withValues(alpha: 0.7), cat.color],
              ),
              boxShadow: [
                BoxShadow(
                  color: cat.color.withValues(alpha: 0.4),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${data.aqi}',
                  style: const TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const Text('AQI',
                    style: TextStyle(color: Colors.white70, letterSpacing: 2)),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Label kategori
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: cat.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              cat.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: cat.color,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 8),

          // Polutan dominan
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.cloud_outlined, color: Colors.black54),
                  SizedBox(width: 8),
                  Text('Polutan dominan'),
                ],
              ),
              Text(
                data.dominantPollutant.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Saran kesehatan
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.health_and_safety, color: Colors.teal),
                const SizedBox(width: 10),
                Expanded(child: Text(healthTip(data.aqi))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ===== Helper =====
({String label, Color color}) aqiCategory(int aqi) {
  if (aqi <= 50) return (label: 'Baik', color: Colors.green);
  if (aqi <= 100) return (label: 'Sedang', color: Colors.yellow.shade700);
  if (aqi <= 150) {
    return (label: 'Tidak sehat (kelompok sensitif)', color: Colors.orange);
  }
  if (aqi <= 200) return (label: 'Tidak sehat', color: Colors.red);
  if (aqi <= 300) return (label: 'Sangat tidak sehat', color: Colors.purple);
  return (label: 'Berbahaya', color: Colors.brown);
}

String healthTip(int aqi) {
  if (aqi <= 50) return 'Udara bersih. Aman untuk beraktivitas di luar ruangan.';
  if (aqi <= 100) {
    return 'Kualitas udara dapat diterima. Orang yang sangat sensitif sebaiknya mengurangi aktivitas berat di luar.';
  }
  if (aqi <= 150) {
    return 'Kelompok sensitif (anak-anak, lansia, penderita asma) sebaiknya mengurangi aktivitas di luar ruangan.';
  }
  if (aqi <= 200) {
    return 'Semua orang mulai terdampak. Kurangi aktivitas di luar dan pertimbangkan memakai masker.';
  }
  if (aqi <= 300) {
    return 'Hindari aktivitas di luar ruangan. Gunakan masker jika terpaksa keluar.';
  }
  return 'Kondisi darurat. Tetap di dalam ruangan dan tutup jendela.';
}