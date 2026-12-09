
void main() {
  // Daftar barang dan harga menggunakan Map
  Map<String, int> hargaBarang = {
    'Beras': 14000,
    'Gula': 16000,
    'Minyak Goreng': 19000,
    'Telur': 28000,
    'Susu': 22000,
  };

  print('========== DAFTAR BARANG ==========');
  hargaBarang.forEach((nama, harga) {
    print('$nama : Rp$harga');
  });

  // Menampung barang yang dibeli
  List<Map<String, dynamic>> daftarBelanja = [];

  print('\n========== RINCIAN BELANJA ==========');

  daftarBelanja = tambahBarang(daftarBelanja, hargaBarang, 'Beras', 2);
  daftarBelanja = tambahBarang(daftarBelanja, hargaBarang, 'Gula', 2);
  daftarBelanja = tambahBarang(daftarBelanja, hargaBarang, 'Telur', 2);
  daftarBelanja = tambahBarang(daftarBelanja, hargaBarang, 'Susu', 3);

  // Menghitung total pembayaran
  int total = 0;

  for (var barang in daftarBelanja) {
    total += barang['subtotal'] as int;
  }

  // Menentukan diskon berdasarkan total belanja
  double persentaseDiskon;

  if (total >= 200000) {
    persentaseDiskon = 0.20;
  } else if (total >= 100000) {
    persentaseDiskon = 0.10;
  } else if (total >= 50000) {
    persentaseDiskon = 0.05;
  } else {
    persentaseDiskon = 0;
  }

  // Menghitung potongan dan total pembayaran
  int potongan = (total * persentaseDiskon).round();
  int pembayaran = total - potongan;

  // Menampilkan struk pembayaran
  print('\n====================================');
  print('          STRUK PEMBELIAN           ');
  print('====================================');
  print('Total Belanja     : Rp$total');
  print('Diskon            : ${persentaseDiskon * 100}%');
  print('Potongan Harga    : Rp$potongan');
  print('------------------------------------');
  print('TOTAL PEMBAYARAN  : Rp$pembayaran');
  print('====================================');
  print('       Terima kasih telah belanja!  ');
}

// Function untuk menambahkan barang ke keranjang
List<Map<String, dynamic>> tambahBarang(
  List<Map<String, dynamic>> daftarBelanja,
  Map<String, int> hargaBarang,
  String namaBarang,
  int jumlah,
) {
  if (hargaBarang.containsKey(namaBarang) && jumlah > 0) {
    int harga = hargaBarang[namaBarang]!;
    int subtotal = harga * jumlah;

    daftarBelanja.add({
      'nama': namaBarang,
      'jumlah': jumlah,
      'harga': harga,
      'subtotal': subtotal,
    });

    print('$namaBarang ($jumlah x Rp$harga) = Rp$subtotal');
  } else {
    print('Barang tidak tersedia atau jumlah tidak valid!');
  }

  return daftarBelanja;
}
