import 'package:flutter/material.dart';

import '../models/auth_user.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../utils/currency_formatter.dart';
import 'product_detail_page.dart';

class CartPage extends StatelessWidget {
  const CartPage({
    required this.items,
    required this.currentUser,
    required this.favoriteIds,
    required this.onUpdateQuantity,
    required this.onRemoveItem,
    required this.onClearCart,
    required this.onCheckoutPressed,
    required this.onLoginPressed,
    required this.onExploreCatalog,
    required this.onToggleFavorite,
    required this.onRemindProduct,
    super.key,
  });

  final List<CartItem> items;
  final AuthUser? currentUser;
  final Set<int> favoriteIds;
  final Future<void> Function(int productId, int quantity) onUpdateQuantity;
  final Future<void> Function(int productId) onRemoveItem;
  final Future<void> Function() onClearCart;
  final Future<void> Function() onCheckoutPressed;
  final Future<void> Function() onLoginPressed;
  final VoidCallback onExploreCatalog;
  final Future<bool> Function(Product product) onToggleFavorite;
  final Future<void> Function(Product product) onRemindProduct;

  @override
  Widget build(BuildContext context) {
    final totalCount = items.fold<int>(0, (sum, item) => sum + item.quantity);
    final totalDiscountedIdr = items.fold<int>(
      0,
      (sum, item) => sum + item.totalDiscountedIdr,
    );
    final totalOriginalIdr = items.fold<int>(
      0,
      (sum, item) => sum + item.totalOriginalIdr,
    );
    final savingsIdr = (totalOriginalIdr - totalDiscountedIdr).clamp(
      0,
      1 << 60,
    );

    return SafeArea(
      child: Column(
        children: [
          Expanded(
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
                                'KERANJANG BELANJA',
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
                                'Keranjangmu',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Atur jumlah produk lalu lanjut ke pembayaran.',
                              ),
                            ],
                          ),
                        ),
                        if (items.isNotEmpty)
                          TextButton.icon(
                            onPressed: onClearCart,
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Color(0xFFE7764A),
                              size: 19,
                            ),
                            label: const Text(
                              'Kosongkan',
                              style: TextStyle(color: Color(0xFFE7764A)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                  sliver: SliverToBoxAdapter(
                    child: _AuthNoticeBanner(
                      user: currentUser,
                      onLoginPressed: onLoginPressed,
                    ),
                  ),
                ),
                if (items.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF167C68,
                                ).withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.shopping_bag_outlined,
                                color: Color(0xFF167C68),
                                size: 34,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Keranjang masih kosong',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tambahkan produk favoritmu dari katalog untuk memulai checkout.',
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
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    sliver: SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _CartItemCard(
                          item: item,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ProductDetailPage(
                                product: item.product,
                                heroTagPrefix: 'cart-${item.product.id}',
                                isFavorite: favoriteIds.contains(
                                  item.product.id,
                                ),
                                onToggleFavorite: onToggleFavorite,
                                onRemindPressed: onRemindProduct,
                              ),
                            ),
                          ),
                          onIncrement: () => onUpdateQuantity(
                            item.product.id,
                            item.quantity + 1,
                          ),
                          onDecrement: () => onUpdateQuantity(
                            item.product.id,
                            item.quantity - 1,
                          ),
                          onRemove: () => onRemoveItem(item.product.id),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          if (items.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE6EBE7))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Total ($totalCount item)',
                          style: const TextStyle(
                            color: Color(0xFF68716D),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CurrencyFormatter.formatIdr(totalDiscountedIdr),
                          style: const TextStyle(
                            color: Color(0xFF167C68),
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (savingsIdr > 0)
                          Text(
                            'Hemat ${CurrencyFormatter.formatIdr(savingsIdr)}',
                            style: const TextStyle(
                              color: Color(0xFFE7764A),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: onCheckoutPressed,
                    icon: Icon(
                      currentUser == null
                          ? Icons.lock_outline_rounded
                          : Icons.payment_rounded,
                      size: 18,
                    ),
                    label: Text(
                      currentUser == null
                          ? 'Masuk & Bayar'
                          : 'Bayar Sekarang',
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AuthNoticeBanner extends StatelessWidget {
  const _AuthNoticeBanner({required this.user, required this.onLoginPressed});

  final AuthUser? user;
  final Future<void> Function() onLoginPressed;

  @override
  Widget build(BuildContext context) {
    if (user != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF167C68).withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF167C68).withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFF167C68),
              child: Text(
                user!.initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Siap bayar sebagai ${user!.name}',
                    style: const TextStyle(
                      color: Color(0xFF18332F),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(user!.email, style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
            const Icon(
              Icons.verified_rounded,
              color: Color(0xFF167C68),
              size: 20,
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE7764A).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE7764A).withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lock_person_outlined,
            color: Color(0xFFE7764A),
            size: 22,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Masuk akun terlebih dahulu untuk menyelesaikan pembayaran.',
              style: TextStyle(
                color: Color(0xFF18332F),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(onPressed: onLoginPressed, child: const Text('Masuk')),
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.onTap,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback onTap;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8EDE9)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  item.product.thumbnail,
                  width: 74,
                  height: 74,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(
                    width: 74,
                    height: 74,
                    child: ColoredBox(
                      color: Color(0xFFE8EDE8),
                      child: Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.product.brand.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF79827D),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: onRemove,
                          tooltip: 'Hapus item',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: Color(0xFF89918D),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF18332F),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            CurrencyFormatter.formatIdr(
                              item.totalDiscountedIdr,
                            ),
                            style: const TextStyle(
                              color: Color(0xFF167C68),
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _QuantityStepper(
                          quantity: item.quantity,
                          onDecrement: onDecrement,
                          onIncrement: onIncrement,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE0E6E2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onDecrement,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.remove, size: 15, color: Color(0xFF18332F)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '$quantity',
              style: const TextStyle(
                color: Color(0xFF18332F),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          InkWell(
            onTap: onIncrement,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.add, size: 15, color: Color(0xFF167C68)),
            ),
          ),
        ],
      ),
    );
  }
}

