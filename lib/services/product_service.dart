import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/product.dart';

class ProductService {
  ProductService({http.Client? client}) : _client = client ?? http.Client();

  static final Uri _productsUri = Uri.parse(
    'https://dummyjson.com/products?limit=30',
  );

  final http.Client _client;

  Future<List<Product>> fetchProducts() async {
    final response = await _client
        .get(_productsUri)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Server mengembalikan kode ${response.statusCode}.');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final productsJson = decoded['products'] as List<dynamic>?;
    if (productsJson == null) {
      throw const FormatException(
        'Daftar produk tidak ditemukan pada respons.',
      );
    }

    return productsJson
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
