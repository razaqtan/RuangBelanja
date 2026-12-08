import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/product.dart';

class ProductPageResult {
  const ProductPageResult({
    required this.products,
    required this.total,
    required this.skip,
    required this.limit,
  });

  final List<Product> products;
  final int total;
  final int skip;
  final int limit;

  bool get hasMore => skip + products.length < total;
}

class ProductService {
  ProductService({http.Client? client}) : _client = client ?? http.Client();

  static const String _baseUrl = 'https://dummyjson.com/products';
  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _client;

  Future<List<Product>> fetchProducts() async {
    final page = await fetchProductsPage(limit: 30, skip: 0);
    return page.products;
  }

  Future<ProductPageResult> fetchProductsPage({
    int limit = 20,
    int skip = 0,
    String? query,
    String? category,
  }) async {
    final normalizedQuery = query?.trim() ?? '';
    final normalizedCategory = category?.trim() ?? 'Semua';
    final hasCategory =
        normalizedCategory.isNotEmpty && normalizedCategory != 'Semua';
    final hasQuery = normalizedQuery.isNotEmpty;

    final Uri uri;
    if (hasCategory && hasQuery) {
      uri = Uri.parse(
        '$_baseUrl/category/${Uri.encodeComponent(normalizedCategory)}?limit=100&skip=0',
      );
    } else if (hasCategory) {
      uri = Uri.parse(
        '$_baseUrl/category/${Uri.encodeComponent(normalizedCategory)}?limit=$limit&skip=$skip',
      );
    } else if (hasQuery) {
      uri = Uri.parse(
        '$_baseUrl/search?q=${Uri.encodeQueryComponent(normalizedQuery)}&limit=$limit&skip=$skip',
      );
    } else {
      uri = Uri.parse('$_baseUrl?limit=$limit&skip=$skip');
    }

    final response = await _client.get(uri).timeout(_timeout);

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

    var products = productsJson
        .whereType<Map>()
        .map((item) => Product.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    if (hasCategory && hasQuery) {
      final lowerQuery = normalizedQuery.toLowerCase();
      products = products.where((product) {
        return product.title.toLowerCase().contains(lowerQuery) ||
            product.brand.toLowerCase().contains(lowerQuery);
      }).toList();
      return ProductPageResult(
        products: products,
        total: products.length,
        skip: 0,
        limit: products.length,
      );
    }

    final total = (decoded['total'] as num?)?.toInt() ?? products.length;
    final respSkip = (decoded['skip'] as num?)?.toInt() ?? skip;
    final respLimit = (decoded['limit'] as num?)?.toInt() ?? limit;

    return ProductPageResult(
      products: products,
      total: total,
      skip: respSkip,
      limit: respLimit,
    );
  }

  Future<List<String>> fetchCategories() async {
    final uri = Uri.parse('$_baseUrl/category-list');
    final response = await _client.get(uri).timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Server mengembalikan kode ${response.statusCode}.');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const FormatException('Daftar kategori tidak valid.');
    }

    return decoded
        .whereType<String>()
        .where((category) => category.trim().isNotEmpty)
        .toList();
  }
}
