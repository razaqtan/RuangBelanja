import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification.dart';
import '../models/order_record.dart';
import '../models/product.dart';
import '../utils/currency_formatter.dart';

class NotificationService {
  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String channelId = 'ruang_belanja_updates';
  static const String channelName = 'Info Produk & Promo';
  static const String channelDescription =
      'Notifikasi stok terbatas, promo diskon, dan pembayaran RuangBelanja.';

  static const String enabledKey = 'notifications_enabled_v1';
  static const String historyKey = 'notification_history_v1';

  final FlutterLocalNotificationsPlugin _plugin;
  final Future<SharedPreferences> Function() _prefsProvider;

  bool _initialized = false;
  int _nextId = 100;

  Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const linuxSettings = LinuxInitializationSettings(
      defaultActionName: 'Buka notifikasi',
    );
    const windowsSettings = WindowsInitializationSettings(
      appName: 'RuangBelanja',
      appUserModelId: 'id.ac.kampus.ruang_belanja',
      guid: 'a8d4e1f2-3c4b-4a5d-9e6f-1234567890ab',
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
      linux: linuxSettings,
      windows: windowsSettings,
    );

    try {
      await _plugin.initialize(settings: initSettings);
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.high,
          ),
        );
      }
      _initialized = true;
    } catch (_) {
      // Keep app functional in test/unsupported environments.
    }
  }

  Future<bool> requestPermission() async {
    await initialize();
    if (kIsWeb) return true;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await androidPlugin?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
    } catch (_) {
      return false;
    }
    return true;
  }

  Future<bool> isNotificationsEnabled() async {
    final prefs = await _prefsProvider();
    return prefs.getBool(enabledKey) ?? true;
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await _prefsProvider();
    await prefs.setBool(enabledKey, enabled);
  }

  Future<List<AppNotification>> loadHistory() async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(historyKey);
    if (raw == null || raw.trim().isEmpty) {
      return <AppNotification>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <AppNotification>[];
      return decoded
          .whereType<Map>()
          .map(
            (item) => AppNotification.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } catch (_) {
      return <AppNotification>[];
    }
  }

  Future<void> saveHistory(List<AppNotification> items) async {
    final prefs = await _prefsProvider();
    final trimmed = items.take(50).toList();
    final encoded = jsonEncode(trimmed.map((item) => item.toJson()).toList());
    await prefs.setString(historyKey, encoded);
  }

  Future<List<AppNotification>> markAllRead(
    List<AppNotification> current,
  ) async {
    final updated = current.map((item) => item.copyWith(isRead: true)).toList();
    await saveHistory(updated);
    return updated;
  }

  Future<List<AppNotification>> clearHistory() async {
    await saveHistory(const <AppNotification>[]);
    return <AppNotification>[];
  }

  Future<AppNotification?> showLowStockNotification(Product product) {
    return _triggerNotification(
      title: 'Stok Terbatas!',
      body:
          '${product.title} hanya tersisa ${product.stock} unit. Segera cek sebelum kehabisan.',
      type: AppNotificationType.lowStock,
      product: product,
    );
  }

  Future<AppNotification?> showBestPromoNotification(Product product) {
    final discount = product.discountPercentage.round();
    final price = CurrencyFormatter.formatIdrFromUsd(product.discountedPrice);
    return _triggerNotification(
      title: 'Promo Diskon Terbaik (-$discount%)',
      body: '${product.title} kini $price dari harga awal.',
      type: AppNotificationType.promo,
      product: product,
    );
  }

  Future<AppNotification?> showProductReminderNotification(Product product) {
    final price = CurrencyFormatter.formatIdrFromUsd(product.discountedPrice);
    return _triggerNotification(
      title: 'Pengingat Produk Pilihan',
      body: 'Jangan lupa cek ${product.title} ($price, stok ${product.stock}).',
      type: AppNotificationType.reminder,
      product: product,
    );
  }

  Future<AppNotification?> showPaymentSuccessNotification(OrderRecord order) {
    final total = CurrencyFormatter.formatIdr(order.totalIdr);
    return _triggerNotification(
      title: 'Pembayaran Berhasil!',
      body:
          'Pesanan ${order.id} sebesar $total via ${order.paymentMethod.label} berhasil dibayar.',
      type: AppNotificationType.payment,
      product: order.items.isNotEmpty ? order.items.first.product : null,
    );
  }

  Future<AppNotification?> _triggerNotification({
    required String title,
    required String body,
    required AppNotificationType type,
    Product? product,
  }) async {
    final enabled = await isNotificationsEnabled();
    if (!enabled) return null;

    await initialize();

    final notificationId = _nextId++;
    const androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    );

    try {
      await _plugin.show(
        id: notificationId,
        title: title,
        body: body,
        notificationDetails: details,
        payload: product?.id.toString(),
      );
    } catch (_) {
      // Ignore platform errors in headless tests while still logging history.
    }

    final entry = AppNotification(
      id: '${DateTime.now().microsecondsSinceEpoch}-$notificationId',
      title: title,
      body: body,
      createdAt: DateTime.now(),
      type: type,
      product: product,
    );

    final history = await loadHistory();
    final updated = [entry, ...history];
    await saveHistory(updated);
    return entry;
  }
}
