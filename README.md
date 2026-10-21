# RuangBelanja

RuangBelanja adalah aplikasi katalog produk Flutter yang mengambil data dinamis dari DummyJSON. Pengguna dapat mencari produk, menyaring kategori, menyimpan favorit selama aplikasi berjalan, dan melihat detail produk.

## Fitur utama

- Memuat 30 produk melalui HTTP dari `https://dummyjson.com/products?limit=30`.
- Menampilkan nama, merek, kategori, harga setelah diskon, rating, gambar, deskripsi, dan stok.
- Mencari berdasarkan nama atau merek dan memfilter berdasarkan kategori.
- Menandai produk favorit selama sesi aplikasi.
- Menangani kondisi memuat, gagal, daftar kosong, serta menyediakan aksi untuk mencoba kembali.
- Menghitung harga setelah diskon dari data API.

## Teknologi

- Flutter dan Dart.
- Package `http` untuk permintaan HTTP.
- `FutureBuilder` untuk menyajikan status asynchronous.
- Material 3 untuk komponen antarmuka.
- DummyJSON Products API sebagai sumber data contoh.

## Menjalankan aplikasi

Pastikan Flutter SDK serta Android Studio/emulator atau perangkat Android sudah tersedia. Dari direktori proyek jalankan:

```sh
flutter pub get
flutter run
```

Untuk menjalankan pengujian dan analisis:

```sh
flutter test
flutter analyze
```

Android memerlukan koneksi internet untuk mengambil data produk. Izin internet sudah ditambahkan pada manifest aplikasi.

## Struktur utama

```text
lib/
  main.dart
  models/product.dart
  screens/catalog_page.dart
  screens/product_detail_page.dart
  services/product_service.dart
  widgets/product_card.dart
test/
  product_test.dart
```

Dokumen proses pengembangan tersedia pada [`LAPORAN.md`](LAPORAN.md). Ganti semua identitas placeholder dan tambahkan screenshot aplikasi sebelum mengekspor laporan ke PDF.

## Sumber

- Flutter: https://docs.flutter.dev/
- Dart: https://dart.dev/guides
- Package HTTP: https://pub.dev/packages/http
- DummyJSON Products: https://dummyjson.com/docs/products
