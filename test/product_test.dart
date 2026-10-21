import 'package:flutter_test/flutter_test.dart';
import 'package:ruang_belanja/models/product.dart';

void main() {
  test('maps product JSON and calculates discounted price', () {
    final product = Product.fromJson({
      'id': 7,
      'title': 'Contoh produk',
      'description': 'Deskripsi contoh',
      'category': 'beauty',
      'price': 100,
      'discountPercentage': 10,
      'rating': 4.5,
      'stock': 12,
      'thumbnail': 'https://example.com/product.webp',
      'brand': 'Contoh Merek',
    });

    expect(product.id, 7);
    expect(product.title, 'Contoh produk');
    expect(product.category, 'beauty');
    expect(product.rating, 4.5);
    expect(product.stock, 12);
    expect(product.discountedPrice, 90);
  });
}
