import 'package:flutter/material.dart';

import '../models/product.dart';
import '../utils/currency_formatter.dart';
import '../widgets/product_card.dart';
import 'product_detail_page.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({
    required this.favorites,
    required this.onToggleFavorite,
    required this.onClearAll,
    required this.onRemindProduct,
    required this.onAddToCart,
    required this.onBuyNow,
    required this.onExploreCatalog,
    super.key,
  });

  final List<Product> favorites;
  final Future<bool> Function(Product product) onToggleFavorite;
  final Future<void> Function() onClearAll;
  final Future<void> Function(Product product) onRemindProduct;
  final Future<void> Function(Product product) onAddToCart;
  final Future<void> Function(Product product) onBuyNow;
  final VoidCallback onExploreCatalog;

  Future<void> _confirmClearAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus semua favorit?'),
        content: const Text(
          'Seluruh produk yang tersimpan di daftar pantau akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus semua'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await onClearAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalDiscountedIdr = favorites.fold<int>(
      0,
      (sum, item) => sum + CurrencyFormatter.toIdr(item.discountedPrice),
    );
    final totalOriginalIdr = favorites.fold<int>(
      0,
      (sum, item) => sum + CurrencyFormatter.toIdr(item.price),
    );
    final totalSavingsIdr = (totalOriginalIdr - totalDiscountedIdr).clamp(
      0,
      1 << 60,
    );

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DAFTAR PANTAU',
                          style: TextStyle(
                            color: const Color(
                              0xFF18332F,
                            ).withValues(alpha: 0.72),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Produk Favorit',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tersimpan lokal dan tetap aman meski aplikasi ditutup.',
                        ),
                      ],
                    ),
                  ),
                  if (favorites.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => _confirmClearAll(context),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Color(0xFFE7764A),
                        size: 19,
                      ),
                      label: const Text(
                        'Bersihkan',
                        style: TextStyle(color: Color(0xFFE7764A)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (favorites.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              sliver: SliverToBoxAdapter(
                child: _SummaryCard(
                  count: favorites.length,
                  totalDiscountedIdr: totalDiscountedIdr,
                  totalSavingsIdr: totalSavingsIdr,
                ),
              ),
            ),
          if (favorites.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.favorite_border_rounded,
                        color: Color(0xFFE7764A),
                        size: 46,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Belum ada produk favorit',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Ketuk ikon hati pada produk di katalog untuk menyimpannya ke daftar pantau.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: onExploreCatalog,
                        icon: const Icon(Icons.storefront_outlined),
                        label: const Text('Jelajahi katalog'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              sliver: SliverGrid.builder(
                itemCount: favorites.length,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 250,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 304,
                ),
                itemBuilder: (context, index) {
                  final product = favorites[index];
                  return ProductCard(
                    product: product,
                    heroTagPrefix: 'favorites',
                    isFavorite: true,
                    onFavoritePressed: () => onToggleFavorite(product),
                    onAddToCart: () => onAddToCart(product),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ProductDetailPage(
                          product: product,
                          heroTagPrefix: 'favorites',
                          isFavorite: true,
                          onToggleFavorite: onToggleFavorite,
                          onRemindPressed: onRemindProduct,
                          onAddToCart: onAddToCart,
                          onBuyNow: onBuyNow,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.count,
    required this.totalDiscountedIdr,
    required this.totalSavingsIdr,
  });

  final int count;
  final int totalDiscountedIdr;
  final int totalSavingsIdr;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF167C68), Color(0xFF0E5346)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count item tersimpan',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormatter.formatIdr(totalDiscountedIdr),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Estimasi total setelah diskon',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (totalSavingsIdr > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Hemat ${CurrencyFormatter.formatIdr(totalSavingsIdr)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
