import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_item.dart';
import '../models/order_record.dart';
import '../models/product.dart';

class CartService {
  CartService({Future<SharedPreferences> Function()? prefsProvider})
    : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String cartKey = 'cart_items_v1';
  static const String ordersKey = 'order_history_v1';

  final Future<SharedPreferences> Function() _prefsProvider;

  Future<List<CartItem>> loadCart() async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(cartKey);
    if (raw == null || raw.trim().isEmpty) return <CartItem>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <CartItem>[];
      return decoded
          .whereType<Map>()
          .map((item) => CartItem.fromJson(Map<String, dynamic>.from(item)))
          .where((item) => item.quantity > 0)
          .toList();
    } catch (_) {
      return <CartItem>[];
    }
  }

  Future<void> saveCart(List<CartItem> items) async {
    final prefs = await _prefsProvider();
    await prefs.setString(
      cartKey,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }

  Future<List<CartItem>> addToCart(
    Product product,
    List<CartItem> current, {
    int quantity = 1,
  }) async {
    final updated = List<CartItem>.from(current);
    final index = updated.indexWhere((item) => item.product.id == product.id);
    if (index >= 0) {
      final existing = updated[index];
      final maxQty = product.stock > 0 ? product.stock : 99;
      final nextQty = (existing.quantity + quantity).clamp(1, maxQty);
      updated[index] = existing.copyWith(quantity: nextQty);
    } else {
      updated.insert(0, CartItem(product: product, quantity: quantity));
    }
    await saveCart(updated);
    return updated;
  }

  Future<List<CartItem>> updateQuantity(
    int productId,
    int quantity,
    List<CartItem> current,
  ) async {
    final updated = List<CartItem>.from(current);
    final index = updated.indexWhere((item) => item.product.id == productId);
    if (index < 0) return updated;

    if (quantity <= 0) {
      updated.removeAt(index);
    } else {
      final maxQty = updated[index].product.stock > 0
          ? updated[index].product.stock
          : 99;
      updated[index] = updated[index].copyWith(
        quantity: quantity.clamp(1, maxQty),
      );
    }
    await saveCart(updated);
    return updated;
  }

  Future<List<CartItem>> removeItem(
    int productId,
    List<CartItem> current,
  ) async {
    final updated = current
        .where((item) => item.product.id != productId)
        .toList();
    await saveCart(updated);
    return updated;
  }

  Future<List<CartItem>> clearCart() async {
    await saveCart(const <CartItem>[]);
    return <CartItem>[];
  }

  Future<List<OrderRecord>> loadOrders() async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(ordersKey);
    if (raw == null || raw.trim().isEmpty) return <OrderRecord>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <OrderRecord>[];
      return decoded
          .whereType<Map>()
          .map((item) => OrderRecord.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return <OrderRecord>[];
    }
  }

  Future<List<OrderRecord>> addOrder(
    OrderRecord order,
    List<OrderRecord> current,
  ) async {
    final updated = [order, ...current];
    final prefs = await _prefsProvider();
    await prefs.setString(
      ordersKey,
      jsonEncode(updated.take(50).map((item) => item.toJson()).toList()),
    );
    return updated;
  }
}

