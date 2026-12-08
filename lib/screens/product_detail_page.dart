import 'package:flutter/material.dart';

import '../models/product.dart';
import '../utils/currency_formatter.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    required this.product,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onRemindPressed,
    this.onAddToCart,
    this.onBuyNow,
    this.heroTagPrefix = 'product',
    super.key,
  });

  final Product product;
  final bool isFavorite;
  final Future<bool> Function(Product product)? onToggleFavorite;
  final Future<void> Function(Product product)? onRemindPressed;
  final Future<void> Function(Product product)? onAddToCart;
  final Future<void> Function(Product product)? onBuyNow;
  final String heroTagPrefix;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late bool _isFavorite;
  int _activeImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.isFavorite;
  }

  Future<void> _handleToggleFavorite() async {
    if (widget.onToggleFavorite != null) {
      final nowFavorite = await widget.onToggleFavorite!(widget.product);
      if (!mounted) return;
      setState(() => _isFavorite = nowFavorite);
    } else {
      setState(() => _isFavorite = !_isFavorite);
    }
  }

  Future<void> _handleReminder() async {
    if (widget.onRemindPressed != null) {
      await widget.onRemindPressed!(widget.product);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pengingat untuk ${widget.product.title} dikirim.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final gallery = product.images.isNotEmpty
        ? product.images
        : (product.thumbnail.isNotEmpty
              ? [product.thumbnail]
              : const <String>[]);
    final isLowOrOut =
        product.stock <= 10 ||
        product.availabilityStatus.toLowerCase().contains('low') ||
        product.availabilityStatus.toLowerCase().contains('out') ||
        product.availabilityStatus.toLowerCase().contains('habis');

    final discountedIdr = CurrencyFormatter.toIdr(product.discountedPrice);
    final originalIdr = CurrencyFormatter.toIdr(product.price);
    final savingsIdr = (originalIdr - discountedIdr).clamp(0, 1 << 60);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail produk'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          IconButton(
            onPressed: _handleToggleFavorite,
            tooltip: _isFavorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: const Color(0xFFE7764A),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _buildImageGallery(gallery, product),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF167C68).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  product.category.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF167C68),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              const Spacer(),
              _AvailabilityBadge(
                label: product.availabilityStatus,
                isWarning: isLowOrOut,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(product.title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                product.brand,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const Spacer(),
              const Icon(
                Icons.star_rounded,
                color: Color(0xFFE69B38),
                size: 19,
              ),
              const SizedBox(width: 4),
              Text(
                '${product.rating.toStringAsFixed(1)} (${product.reviews.length} ulasan)',
                style: const TextStyle(
                  color: Color(0xFF18332F),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE6EBE7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      CurrencyFormatter.formatIdr(discountedIdr),
                      style: const TextStyle(
                        color: Color(0xFF167C68),
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (product.discountPercentage > 0) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFFE7764A,
                          ).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '-${product.discountPercentage.round()}%',
                          style: const TextStyle(
                            color: Color(0xFFE7764A),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (product.discountPercentage > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        CurrencyFormatter.formatIdr(originalIdr),
                        style: const TextStyle(
                          color: Color(0xFF89918D),
                          fontSize: 13,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Hemat ${CurrencyFormatter.formatIdr(savingsIdr)}',
                        style: const TextStyle(
                          color: Color(0xFFE7764A),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (widget.onRemindPressed != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _handleReminder,
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Kirim Pengingat Notifikasi Produk'),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Tentang produk',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            product.description,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          _buildInfoCard(product),
          const SizedBox(height: 22),
          Text(
            'Ulasan pembeli (${product.reviews.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          if (product.reviews.isEmpty)
            const Text('Belum ada ulasan untuk produk ini.')
          else
            ...product.reviews.map((review) => _ReviewCard(review: review)),
        ],
      ),
      bottomNavigationBar:
          (widget.onAddToCart == null && widget.onBuyNow == null)
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE6EBE7))),
                ),
                child: Row(
                  children: [
                    if (widget.onAddToCart != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => widget.onAddToCart!(product),
                          icon: const Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 18,
                          ),
                          label: const Text('Keranjang'),
                        ),
                      ),
                    if (widget.onAddToCart != null && widget.onBuyNow != null)
                      const SizedBox(width: 10),
                    if (widget.onBuyNow != null)
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: () => widget.onBuyNow!(product),
                          icon: const Icon(Icons.payment_rounded, size: 18),
                          label: const Text('Beli Sekarang'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildImageGallery(List<String> gallery, Product product) {
    if (gallery.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: const AspectRatio(
          aspectRatio: 1.12,
          child: ColoredBox(
            color: Color(0xFFE8EDE8),
            child: Icon(Icons.image_not_supported_outlined, size: 48),
          ),
        ),
      );
    }

    return Column(
      children: [
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 1.12,
                child: ColoredBox(
                  color: Colors.white,
                  child: PageView.builder(
                    itemCount: gallery.length,
                    onPageChanged: (index) =>
                        setState(() => _activeImageIndex = index),
                    itemBuilder: (context, index) {
                      final image = Image.network(
                        gallery[index],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const ColoredBox(
                              color: Color(0xFFE8EDE8),
                              child: Icon(
                                Icons.image_not_supported_outlined,
                                size: 48,
                              ),
                            ),
                      );
                      if (index == 0) {
                        return Hero(
                          tag: '${widget.heroTagPrefix}-${product.id}',
                          child: image,
                        );
                      }
                      return image;
                    },
                  ),
                ),
              ),
            ),
            if (gallery.length > 1)
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF18332F).withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_activeImageIndex + 1}/${gallery.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (gallery.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(gallery.length, (index) {
              final active = index == _activeImageIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFF167C68)
                      : const Color(0xFFCBD4CE),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildInfoCard(Product product) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6EBE7)),
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.inventory_2_outlined,
            label: 'Stok tersedia',
            value: '${product.stock} unit',
          ),
          const Divider(height: 20),
          _InfoRow(
            icon: Icons.verified_user_outlined,
            label: 'Garansi',
            value: product.warrantyInformation,
          ),
          const Divider(height: 20),
          _InfoRow(
            icon: Icons.local_shipping_outlined,
            label: 'Pengiriman',
            value: product.shippingInformation,
          ),
        ],
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  const _AvailabilityBadge({required this.label, required this.isWarning});

  final String label;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final color = isWarning ? const Color(0xFFE7764A) : const Color(0xFF167C68);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF167C68), size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF79827D),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF18332F),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final ProductReview review;

  @override
  Widget build(BuildContext context) {
    final formattedDate = review.date.length >= 10
        ? review.date.substring(0, 10)
        : review.date;
    final initial = review.reviewerName.trim().isNotEmpty
        ? review.reviewerName.trim()[0].toUpperCase()
        : 'P';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6EBE7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: const Color(
                  0xFF167C68,
                ).withValues(alpha: 0.14),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Color(0xFF167C68),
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
                      review.reviewerName,
                      style: const TextStyle(
                        color: Color(0xFF18332F),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (formattedDate.isNotEmpty)
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          color: Color(0xFF89918D),
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE69B38).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFE69B38),
                      size: 14,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      review.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: Color(0xFF18332F),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.comment,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}
