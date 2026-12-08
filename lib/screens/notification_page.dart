import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../models/product.dart';
import 'product_detail_page.dart';

class NotificationPage extends StatelessWidget {
  const NotificationPage({
    required this.notifications,
    required this.notificationsEnabled,
    required this.isCheckingPromo,
    required this.favoriteIds,
    required this.onToggleEnabled,
    required this.onCheckBestPromo,
    required this.onMarkAllRead,
    required this.onClearHistory,
    required this.onToggleFavorite,
    required this.onRemindProduct,
    required this.onAddToCart,
    required this.onBuyNow,
    super.key,
  });

  final List<AppNotification> notifications;
  final bool notificationsEnabled;
  final bool isCheckingPromo;
  final Set<int> favoriteIds;
  final ValueChanged<bool> onToggleEnabled;
  final Future<void> Function() onCheckBestPromo;
  final Future<void> Function() onMarkAllRead;
  final Future<void> Function() onClearHistory;
  final Future<bool> Function(Product product) onToggleFavorite;
  final Future<void> Function(Product product) onRemindProduct;
  final Future<void> Function(Product product) onAddToCart;
  final Future<void> Function(Product product) onBuyNow;

  @override
  Widget build(BuildContext context) {
    final unreadCount = notifications.where((item) => !item.isRead).length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          Text(
            'PUSAT NOTIFIKASI',
            style: TextStyle(
              color: const Color(0xFF18332F).withValues(alpha: 0.72),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Notifikasi &\nPengingat',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          const Text(
            'Atur pemberitahuan stok terbatas, promo diskon, dan status pembayaran.',
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE6EBE7)),
            ),
            child: SwitchListTile(
              value: notificationsEnabled,
              onChanged: onToggleEnabled,
              title: const Text(
                'Aktifkan notifikasi lokal',
                style: TextStyle(
                  color: Color(0xFF18332F),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              subtitle: const Text(
                'Terima info saat memfavoritkan stok <= 10, promo, atau bayar pesanan.',
                style: TextStyle(fontSize: 12),
              ),
              activeThumbColor: const Color(0xFF167C68),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE6EBE7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Deteksi Promo Terbaik',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Cari produk dengan persentase diskon tertinggi dari katalog API dan tampilkan notifikasi di perangkat.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: (!notificationsEnabled || isCheckingPromo)
                        ? null
                        : onCheckBestPromo,
                    icon: isCheckingPromo
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.local_offer_outlined),
                    label: Text(
                      isCheckingPromo
                          ? 'Mencari promo terbaik...'
                          : 'Cek Promo Diskon Terbaik',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Riwayat notifikasi (${notifications.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (unreadCount > 0)
                TextButton(
                  onPressed: onMarkAllRead,
                  child: const Text('Tandai dibaca'),
                ),
              if (notifications.isNotEmpty)
                TextButton(
                  onPressed: onClearHistory,
                  child: const Text(
                    'Hapus',
                    style: TextStyle(color: Color(0xFFE7764A)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (notifications.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE6EBE7)),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: Color(0xFF79827D),
                    size: 40,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada riwayat notifikasi',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Favoritkan produk dengan stok menipis atau tekan tombol Cek Promo di atas.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...notifications.map(
              (item) => _NotificationTile(
                notification: item,
                onTap: item.product == null
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ProductDetailPage(
                            product: item.product!,
                            heroTagPrefix: 'notif-${item.id}',
                            isFavorite: favoriteIds.contains(item.product!.id),
                            onToggleFavorite: onToggleFavorite,
                            onRemindPressed: onRemindProduct,
                            onAddToCart: onAddToCart,
                            onBuyNow: onBuyNow,
                          ),
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, this.onTap});

  final AppNotification notification;
  final VoidCallback? onTap;

  IconData _iconForType(AppNotificationType type) {
    switch (type) {
      case AppNotificationType.lowStock:
        return Icons.warning_amber_rounded;
      case AppNotificationType.promo:
        return Icons.local_offer_outlined;
      case AppNotificationType.reminder:
        return Icons.notifications_active_outlined;
      case AppNotificationType.payment:
        return Icons.receipt_long_rounded;
    }
  }

  Color _colorForType(AppNotificationType type) {
    switch (type) {
      case AppNotificationType.lowStock:
        return const Color(0xFFE7764A);
      case AppNotificationType.promo:
        return const Color(0xFF167C68);
      case AppNotificationType.reminder:
        return const Color(0xFF18332F);
      case AppNotificationType.payment:
        return const Color(0xFF167C68);
    }
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    return '$hour:$minute · $day/$month';
  }

  @override
  Widget build(BuildContext context) {
    final accent = _colorForType(notification.type);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE6EBE7)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _iconForType(notification.type),
                    color: accent,
                    size: 20,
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
                              notification.title,
                              style: const TextStyle(
                                color: Color(0xFF18332F),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (!notification.isRead)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE7764A),
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification.body,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatTime(notification.createdAt),
                        style: const TextStyle(
                          color: Color(0xFF89918D),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
