import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';

class FavoriteStorageService {
  FavoriteStorageService({Future<SharedPreferences> Function()? prefsProvider})
    : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String favoritesKey = 'favorite_products_v1';

  final Future<SharedPreferences> Function() _prefsProvider;

  Future<List<Product>> loadFavorites() async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(favoritesKey);
    if (raw == null || raw.trim().isEmpty) {
      return <Product>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Product>[];
      return decoded
          .whereType<Map>()
          .map((item) => Product.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return <Product>[];
    }
  }

  Future<void> saveFavorites(List<Product> favorites) async {
    final prefs = await _prefsProvider();
    final encoded = jsonEncode(favorites.map((item) => item.toJson()).toList());
    await prefs.setString(favoritesKey, encoded);
  }

  Future<({List<Product> favorites, bool isAdded})> toggleFavorite(
    Product product,
    List<Product> current,
  ) async {
    final updated = List<Product>.from(current);
    final existingIndex = updated.indexWhere((item) => item.id == product.id);
    final bool isAdded;
    if (existingIndex >= 0) {
      updated.removeAt(existingIndex);
      isAdded = false;
    } else {
      updated.insert(0, product);
      isAdded = true;
    }
    await saveFavorites(updated);
    return (favorites: updated, isAdded: isAdded);
  }

  Future<List<Product>> removeFavorite(
    int productId,
    List<Product> current,
  ) async {
    final updated = current.where((item) => item.id != productId).toList();
    await saveFavorites(updated);
    return updated;
  }

  Future<List<Product>> clearFavorites() async {
    await saveFavorites(const <Product>[]);
    return <Product>[];
  }
}

