import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ruang_belanja/models/app_notification.dart';
import 'package:ruang_belanja/models/cart_item.dart';
import 'package:ruang_belanja/models/order_record.dart';
import 'package:ruang_belanja/models/product.dart';
import 'package:ruang_belanja/screens/cart_page.dart';
import 'package:ruang_belanja/services/auth_service.dart';
import 'package:ruang_belanja/services/cart_service.dart';
import 'package:ruang_belanja/services/favorite_storage_service.dart';
import 'package:ruang_belanja/services/notification_service.dart';
import 'package:ruang_belanja/services/product_service.dart';
import 'package:ruang_belanja/utils/currency_formatter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CurrencyFormatter', () {
    test('converts USD to IDR and formats with thousand separators', () {
      expect(CurrencyFormatter.toIdr(10), 160000);
      expect(CurrencyFormatter.formatIdr(0), 'Rp0');
      expect(CurrencyFormatter.formatIdr(160000), 'Rp160.000');
      expect(CurrencyFormatter.formatIdr(1430400), 'Rp1.430.400');
      expect(CurrencyFormatter.formatIdrFromUsd(5), 'Rp80.000');
    });
  });

  group('Product model', () {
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
      expect(product.images, ['https://example.com/product.webp']);
      expect(product.availabilityStatus, 'Tersedia');
      expect(product.warrantyInformation, 'Informasi garansi tidak tersedia');
      expect(product.shippingInformation, 'Estimasi pengiriman standar');
      expect(product.reviews, isEmpty);
    });

    test('maps UAS detail fields and round-trips through toJson', () {
      final product = Product.fromJson({
        'id': 12,
        'title': 'Serum Vitamin C',
        'description': 'Mencerahkan kulit',
        'category': 'skin-care',
        'price': 50,
        'discountPercentage': 20,
        'rating': 4.8,
        'stock': 5,
        'thumbnail': 'https://example.com/thumb.webp',
        'brand': 'GlowLab',
        'images': [
          'https://example.com/img1.webp',
          'https://example.com/img2.webp',
        ],
        'availabilityStatus': 'Low Stock',
        'warrantyInformation': '1 year warranty',
        'shippingInformation': 'Ships in 1-2 business days',
        'reviews': [
          {
            'rating': 5,
            'comment': 'Sangat bagus!',
            'date': '2026-10-01T10:00:00.000Z',
            'reviewerName': 'Aulia',
            'reviewerEmail': 'aulia@example.com',
          },
        ],
      });

      final roundTripped = Product.fromJson(product.toJson());
      expect(roundTripped.images, [
        'https://example.com/img1.webp',
        'https://example.com/img2.webp',
      ]);
      expect(roundTripped.availabilityStatus, 'Low Stock');
      expect(roundTripped.warrantyInformation, '1 year warranty');
      expect(roundTripped.shippingInformation, 'Ships in 1-2 business days');
      expect(roundTripped.reviews.length, 1);
      expect(roundTripped.reviews.first.reviewerName, 'Aulia');
      expect(roundTripped.reviews.first.rating, 5);
    });

    test('sorts products by price, rating, and discount', () {
      const cheapHighRating = Product(
        id: 1,
        title: 'A',
        description: '',
        category: 'beauty',
        price: 20,
        discountPercentage: 10,
        rating: 4.9,
        stock: 10,
        thumbnail: '',
        brand: 'BrandA',
      );
      const expensiveBigDiscount = Product(
        id: 2,
        title: 'B',
        description: '',
        category: 'beauty',
        price: 100,
        discountPercentage: 50,
        rating: 3.5,
        stock: 4,
        thumbnail: '',
        brand: 'BrandB',
      );
      const medium = Product(
        id: 3,
        title: 'C',
        description: '',
        category: 'beauty',
        price: 30,
        discountPercentage: 0,
        rating: 4.2,
        stock: 8,
        thumbnail: '',
        brand: 'BrandC',
      );

      final items = [expensiveBigDiscount, medium, cheapHighRating];

      expect(
        sortProducts(
          items,
          ProductSortOption.priceLowToHigh,
        ).map((e) => e.id).toList(),
        [1, 3, 2],
      );
      expect(
        sortProducts(
          items,
          ProductSortOption.priceHighToLow,
        ).map((e) => e.id).toList(),
        [2, 3, 1],
      );
      expect(
        sortProducts(
          items,
          ProductSortOption.highestRating,
        ).map((e) => e.id).toList(),
        [1, 3, 2],
      );
      expect(
        sortProducts(
          items,
          ProductSortOption.biggestDiscount,
        ).map((e) => e.id).toList(),
        [2, 1, 3],
      );
    });
  });

  group('FavoriteStorageService', () {
    test('persists, reloads, and clears favorite products', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = FavoriteStorageService();

      const product = Product(
        id: 99,
        title: 'Headphone Wireless',
        description: 'Audio jernih',
        category: 'electronics',
        price: 80,
        discountPercentage: 15,
        rating: 4.7,
        stock: 6,
        thumbnail: 'https://example.com/hp.png',
        brand: 'SoundPro',
      );

      final added = await storage.toggleFavorite(product, const []);
      expect(added.isAdded, isTrue);
      expect(added.favorites.length, 1);

      final reloaded = await storage.loadFavorites();
      expect(reloaded.length, 1);
      expect(reloaded.first.id, 99);
      expect(reloaded.first.title, 'Headphone Wireless');

      final removed = await storage.toggleFavorite(product, reloaded);
      expect(removed.isAdded, isFalse);
      expect(await storage.loadFavorites(), isEmpty);
    });
  });

  group('AuthService', () {
    test('supports demo login, registration, session reload, and logout', () async {
      SharedPreferences.setMockInitialValues({});
      final auth = AuthService();

      expect(await auth.loadCurrentUser(), isNull);

      final demoUser = await auth.login(
        email: AuthService.demoEmail,
        password: AuthService.demoPassword,
      );
      expect(demoUser.email, AuthService.demoEmail);
      expect((await auth.loadCurrentUser())?.id, demoUser.id);

      await auth.logout();
      expect(await auth.loadCurrentUser(), isNull);

      final registered = await auth.register(
        name: 'Budi Santoso',
        email: 'budi@example.com',
        password: 'password123',
        address: 'Jl. Merdeka No. 1',
      );
      expect(registered.name, 'Budi Santoso');
      expect((await auth.loadCurrentUser())?.email, 'budi@example.com');

      await auth.logout();
      expect(
        auth.login(email: 'budi@example.com', password: 'wrongpass'),
        throwsFormatException,
      );
    });
  });

  group('CartService', () {
    test('manages cart items, IDR totals, and order history', () async {
      SharedPreferences.setMockInitialValues({});
      final cartService = CartService();

      const product = Product(
        id: 10,
        title: 'Sepatu Lari',
        description: 'Ringan',
        category: 'mens-shoes',
        price: 10,
        discountPercentage: 10,
        rating: 4.6,
        stock: 5,
        thumbnail: '',
        brand: 'RunFast',
      );

      var cart = await cartService.addToCart(product, const []);
      expect(cart.length, 1);
      expect(cart.first.quantity, 1);
      expect(cart.first.unitDiscountedIdr, 144000);

      cart = await cartService.updateQuantity(10, 2, cart);
      expect(cart.first.quantity, 2);
      expect(cart.first.totalDiscountedIdr, 288000);

      final reloadedCart = await cartService.loadCart();
      expect(reloadedCart.first.quantity, 2);

      final order = OrderRecord(
        id: 'RB-2026-01',
        userId: 'user-demo-1',
        buyerName: 'Mahsa',
        shippingAddress: 'Malang',
        paymentMethod: PaymentMethod.qris,
        items: reloadedCart,
        subtotalIdr: 288000,
        serviceFeeIdr: 2000,
        totalIdr: 290000,
        createdAt: DateTime(2026, 11, 28),
      );

      final orders = await cartService.addOrder(order, const []);
      expect(orders.length, 1);
      expect((await cartService.loadOrders()).first.totalIdr, 290000);

      final cleared = await cartService.clearCart();
      expect(cleared, isEmpty);
    });
  });

  group('ProductService', () {
    test('fetches paginated products and categories', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/products/category-list') {
          return http.Response(jsonEncode(['beauty', 'fragrances']), 200);
        }
        if (request.url.path == '/products') {
          return http.Response(
            jsonEncode({
              'products': [
                {
                  'id': 1,
                  'title': 'Mascara',
                  'description': 'Desc',
                  'category': 'beauty',
                  'price': 10,
                  'discountPercentage': 10,
                  'rating': 4.1,
                  'stock': 20,
                  'thumbnail': '',
                  'brand': 'Essence',
                },
              ],
              'total': 50,
              'skip': 0,
              'limit': 20,
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final service = ProductService(client: mockClient);
      final page = await service.fetchProductsPage(limit: 20, skip: 0);
      expect(page.products.length, 1);
      expect(page.total, 50);
      expect(page.hasMore, isTrue);

      final categories = await service.fetchCategories();
      expect(categories, ['beauty', 'fragrances']);
    });

    test('throws exception on non-200 HTTP response', () async {
      final mockClient = MockClient(
        (_) async => http.Response('Server error', 500),
      );
      final service = ProductService(client: mockClient);

      expect(service.fetchProductsPage(), throwsException);
    });
  });

  group('NotificationService', () {
    test('records Rupiah notifications and respects enabled flag', () async {
      SharedPreferences.setMockInitialValues({});
      final service = NotificationService();

      const lowStockProduct = Product(
        id: 5,
        title: 'Parfum Mewah',
        description: 'Tahan lama',
        category: 'fragrances',
        price: 10,
        discountPercentage: 20,
        rating: 4.8,
        stock: 4,
        thumbnail: '',
        brand: 'Luxe',
      );

      final promoEntry = await service.showBestPromoNotification(
        lowStockProduct,
      );
      expect(promoEntry, isNotNull);
      expect(promoEntry!.type, AppNotificationType.promo);
      expect(promoEntry.body, contains('Rp128.000'));

      final history = await service.loadHistory();
      expect(history.length, 1);
      expect(history.first.product?.id, 5);

      await service.setNotificationsEnabled(false);
      final suppressed = await service.showLowStockNotification(
        lowStockProduct,
      );
      expect(suppressed, isNull);
    });
  });

  testWidgets('CartPage prompts login before payment when user is logged out', (
    tester,
  ) async {
    const product = Product(
      id: 1,
      title: 'Kopi Arabika',
      description: 'Harum',
      category: 'groceries',
      price: 5,
      discountPercentage: 0,
      rating: 4.9,
      stock: 15,
      thumbnail: '',
      brand: 'Nusantara',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CartPage(
            items: const [CartItem(product: product, quantity: 2)],
            currentUser: null,
            favoriteIds: const {},
            onUpdateQuantity: (_, _) async {},
            onRemoveItem: (_) async {},
            onClearCart: () async {},
            onCheckoutPressed: () async {},
            onLoginPressed: () async {},
            onExploreCatalog: () {},
            onToggleFavorite: (_) async => false,
            onRemindProduct: (_) async {},
          ),
        ),
      ),
    );

    expect(find.text('Rp160.000'), findsWidgets);
    expect(find.text('Masuk & Bayar'), findsOneWidget);
  });
}
