import '../utils/currency_formatter.dart';
import 'product.dart';

class CartItem {
  const CartItem({required this.product, this.quantity = 1});

  final Product product;
  final int quantity;

  double get totalDiscountedUsd => product.discountedPrice * quantity;
  double get totalOriginalUsd => product.price * quantity;

  int get unitDiscountedIdr => CurrencyFormatter.toIdr(product.discountedPrice);
  int get totalDiscountedIdr => CurrencyFormatter.toIdr(totalDiscountedUsd);
  int get totalOriginalIdr => CurrencyFormatter.toIdr(totalOriginalUsd);

  CartItem copyWith({int? quantity}) {
    return CartItem(product: product, quantity: quantity ?? this.quantity);
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final productMap = json['product'];
    return CartItem(
      product: productMap is Map
          ? Product.fromJson(Map<String, dynamic>.from(productMap))
          : const Product(
              id: 0,
              title: 'Produk',
              description: '',
              category: 'lainnya',
              price: 0,
              discountPercentage: 0,
              rating: 0,
              stock: 0,
              thumbnail: '',
              brand: 'RuangBelanja',
            ),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {'product': product.toJson(), 'quantity': quantity};
  }
}

