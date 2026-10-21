# LAPORAN PENGEMBANGAN APLIKASI RUANGBELANJA

> **Catatan sebelum dikumpulkan:** lengkapi seluruh teks di dalam tanda kurung siku, tambahkan screenshot aktual pada bagian 2.2, lalu ekspor dokumen ini ke PDF. Saya tidak mengisi identitas atau logo kampus yang belum diberikan.

## COVER

**LAPORAN PENGEMBANGAN APLIKASI RUANGBELANJA**  
Mata Kuliah: [Nama Mata Kuliah]

[Tempatkan logo fakultas di sini]

Disusun oleh:  
Nama: [Nama Mahasiswa]  
NIM: [Nomor Induk Mahasiswa]  
Jurusan: [Nama Jurusan]

[Nama Perguruan Tinggi]  
[Tahun Penyusunan]

# BAB I. PENDAHULUAN

## 1.1 Latar Belakang dan Gambaran Aplikasi

Informasi produk dari berbagai kategori dapat membantu pengguna membandingkan nama produk, merek, harga, rating, dan ketersediaan sebelum menentukan pilihan. Aplikasi RuangBelanja dikembangkan sebagai katalog produk mobile yang mengambil data secara dinamis dari API, sehingga informasi yang ditampilkan tidak ditulis satu per satu secara statis di dalam antarmuka.

Tujuan pengembangan adalah menerapkan pengambilan data HTTP, pengolahan JSON menjadi objek Dart, asynchronous programming, dan penyajian data dalam antarmuka Flutter. Sasaran pengguna adalah orang yang ingin menjelajahi dan membandingkan contoh produk melalui perangkat mobile. Aplikasi menyediakan katalog, pencarian, filter kategori, favorit sementara, dan halaman detail.

## 1.2 Fitur Aplikasi

- Katalog menampilkan gambar, judul, merek, rating, dan harga hasil perhitungan diskon.
- Pencarian mencocokkan kata kunci terhadap nama produk dan merek.
- Filter kategori menggunakan nilai kategori yang diperoleh dari produk API.
- Favorit menyimpan pilihan dalam memori selama aplikasi masih berjalan.
- Detail menyajikan kategori, deskripsi, harga awal, harga diskon, rating, dan stok.
- Status loading, pesan error dengan tombol coba lagi, serta tampilan untuk hasil kosong memberi umpan balik selama proses pemuatan data.

# BAB II. PEMBAHASAN

## 2.1 Persiapan Project dan Package

Project dibuat menggunakan Flutter dengan nama paket `ruang_belanja`. Struktur platform Android, iOS, web, desktop, dan folder pengujian dihasilkan oleh perintah `flutter create`. Kode aplikasi diatur di dalam folder `lib` berdasarkan tanggung jawabnya:

- `lib/main.dart`: konfigurasi tema Material 3 dan entry point aplikasi.
- `lib/models/product.dart`: model produk dan pemetaan JSON.
- `lib/services/product_service.dart`: permintaan HTTP, pemeriksaan status, dan decoding JSON.
- `lib/screens/catalog_page.dart`: katalog, status asynchronous, pencarian, filter, dan favorit.
- `lib/screens/product_detail_page.dart`: informasi detail produk.
- `lib/widgets/product_card.dart`: kartu produk yang dapat dipakai ulang.
- `test/product_test.dart`: pengujian pemetaan model serta harga diskon.

Package tambahan `http` digunakan untuk mengirim permintaan GET ke API tanpa mengimplementasikan protokol HTTP secara manual. Flutter Material menyediakan komponen antarmuka. Pengambilan data menggunakan `Future` dan `FutureBuilder` bawaan Flutter.

## 2.2 Desain Antarmuka Pengguna (User Interface)

Halaman katalog menampilkan identitas aplikasi, pencarian, chip kategori, jumlah hasil, serta grid kartu produk. Tombol hati pada header mengaktifkan tampilan favorit. Kartu menampilkan gambar, merek, nama, diskon, rating, dan harga. Saat kartu dipilih, aplikasi membuka halaman detail dengan deskripsi dan jumlah stok. Warna hijau digunakan untuk aksi dan harga, sementara warna koral menandai diskon/favorit.

**Gambar 1. Halaman katalog RuangBelanja**  
Keterangan: Screenshot halaman katalog setelah data produk berhasil dimuat.  
[Tambahkan screenshot katalog di sini]

**Gambar 2. Filter dan hasil pencarian**  
Keterangan: Screenshot kategori terpilih atau kata kunci pencarian beserta hasil yang sesuai.  
[Tambahkan screenshot filter/pencarian di sini]

**Gambar 3. Halaman detail produk**  
Keterangan: Screenshot detail yang memperlihatkan deskripsi, harga, rating, dan stok produk.  
[Tambahkan screenshot halaman detail di sini]

**Gambar 4. Kondisi gagal memuat data (opsional)**  
Keterangan: Pesan kesalahan dan tombol untuk mengulangi permintaan.  
[Tambahkan screenshot kondisi error bila tersedia]

## 2.3 Implementasi Pengambilan dan Pengolahan Data dari API

API yang digunakan adalah `https://dummyjson.com/products?limit=30`, yaitu endpoint daftar produk DummyJSON. Respons berupa objek JSON yang berisi daftar `products` dan metadata `total`, `skip`, serta `limit`. Setiap produk menyediakan atribut seperti `id`, `title`, `description`, `category`, `price`, `discountPercentage`, `rating`, `stock`, `brand`, dan `thumbnail`. Aplikasi memilih atribut yang relevan untuk katalog dan detail.

Service mengirim permintaan GET secara asynchronous. Respons selain kode HTTP 200 dianggap gagal. Isi respons di-decode sebagai JSON; elemen dalam `products` dipetakan menjadi objek `Product`. Tipe angka diterima sebagai `num`, kemudian dikonversi menjadi `int` atau `double`. Nilai opsional memiliki nilai cadangan agar data yang tidak lengkap tidak langsung menghentikan aplikasi.

Potongan kode pemetaan model:

```dart
factory Product.fromJson(Map<String, dynamic> json) {
  return Product(
    id: (json['id'] as num?)?.toInt() ?? 0,
    title: json['title'] as String? ?? 'Produk tanpa nama',
    category: json['category'] as String? ?? 'lainnya',
    price: (json['price'] as num?)?.toDouble() ?? 0,
    discountPercentage:
        (json['discountPercentage'] as num?)?.toDouble() ?? 0,
    rating: (json['rating'] as num?)?.toDouble() ?? 0,
    stock: (json['stock'] as num?)?.toInt() ?? 0,
    thumbnail: json['thumbnail'] as String? ?? '',
    description: json['description'] as String? ?? '',
    brand: json['brand'] as String? ?? 'Pilihan RuangBelanja',
  );
}
```

Harga setelah diskon dihitung dengan rumus `harga × (1 - persentaseDiskon / 100)`. Hasil perhitungan digunakan dalam kartu katalog dan halaman detail; nilai harga awal tetap disediakan sebagai pembanding.

Potongan kode pengambilan data:

```dart
final response = await _client
    .get(_productsUri)
    .timeout(const Duration(seconds: 15));

if (response.statusCode != 200) {
  throw Exception('Server mengembalikan kode ${response.statusCode}.');
}

final decoded = jsonDecode(response.body) as Map<String, dynamic>;
final productsJson = decoded['products'] as List<dynamic>?;
if (productsJson == null) {
  throw const FormatException('Daftar produk tidak ditemukan pada respons.');
}

return productsJson
    .map((item) => Product.fromJson(item as Map<String, dynamic>))
    .toList();
```

`CatalogPage` menyimpan `Future<List<Product>>` dan meneruskannya ke `FutureBuilder`. Status `waiting` menampilkan indikator dan teks pemuatan. Ketika terjadi kesalahan jaringan, timeout, status HTTP gagal, atau format data tidak sesuai, tampilan error memberi petunjuk dan tombol coba lagi. Jika daftar kosong, aplikasi menampilkan pesan kosong. Pada kondisi sukses, data difilter menurut pencarian, kategori, dan status favorit, lalu disajikan dalam grid.

## BAB III. PENUTUP

### 3.1 Kesimpulan

RuangBelanja telah dikembangkan menggunakan Flutter dan Dart dengan data produk dari API DummyJSON. Implementasi mencakup permintaan HTTP asynchronous, pemeriksaan status respons, pemetaan JSON ke model Dart, tampilan katalog dan detail, serta penanganan kondisi loading, error, dan data kosong. Pengujian otomatis model dan analisis statis dijalankan pada source aplikasi. Berdasarkan pengujian tersebut, fitur yang diuji berfungsi sesuai tujuan pengembangan. Pengujian interaksi dan tampilan akhir tetap perlu dilakukan pada emulator atau perangkat target.

### 3.2 Saran

Pengembangan selanjutnya dapat menambahkan penyimpanan favorit secara lokal, pemuatan halaman berikutnya, pengurutan harga/rating, pengujian service dengan respons HTTP tiruan, serta format mata uang sesuai kebutuhan pengguna. Screenshot dari emulator dan identitas institusi perlu dilengkapi sebelum laporan dikumpulkan.

## DAFTAR PUSTAKA

1. Flutter. “Flutter Documentation.” https://docs.flutter.dev/ (diakses [tanggal akses]).
2. Dart. “Dart Documentation.” https://dart.dev/guides (diakses [tanggal akses]).
3. Dart packages. “http package.” https://pub.dev/packages/http (diakses [tanggal akses]).
4. DummyJSON. “Products.” https://dummyjson.com/docs/products (diakses [tanggal akses]).
