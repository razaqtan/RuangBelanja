import 'cart_item.dart';

enum PaymentMethod {
  qris('QRIS', 'Scan QRIS instan dari semua e-wallet & m-banking'),
  bankTransfer('Transfer Bank', 'Virtual Account BCA, BRI, atau Mandiri'),
  eWallet('E-Wallet', 'GoPay, OVO, atau DANA'),
  cod('Bayar di Tempat (COD)', 'Bayar tunai saat kurir tiba');

  const PaymentMethod(this.label, this.description);

  final String label;
  final String description;

  static PaymentMethod fromName(String? value) {
    return PaymentMethod.values.firstWhere(
      (method) => method.name == value,
      orElse: () => PaymentMethod.qris,
    );
  }
}

class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.userId,
    required this.buyerName,
    required this.shippingAddress,
    required this.paymentMethod,
    required this.items,
    required this.subtotalIdr,
    required this.serviceFeeIdr,
    required this.totalIdr,
    required this.createdAt,
    this.status = 'Lunas',
  });

  final String id;
  final String userId;
  final String buyerName;
  final String shippingAddress;
  final PaymentMethod paymentMethod;
  final List<CartItem> items;
  final int subtotalIdr;
  final int serviceFeeIdr;
  final int totalIdr;
  final DateTime createdAt;
  final String status;

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>?)
        ?.whereType<Map>()
        .map((item) => CartItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    return OrderRecord(
      id: json['id'] as String? ?? 'RB-0000',
      userId: json['userId'] as String? ?? '',
      buyerName: json['buyerName'] as String? ?? 'Pembeli',
      shippingAddress: json['shippingAddress'] as String? ?? '',
      paymentMethod: PaymentMethod.fromName(json['paymentMethod'] as String?),
      items: rawItems ?? const <CartItem>[],
      subtotalIdr: (json['subtotalIdr'] as num?)?.toInt() ?? 0,
      serviceFeeIdr: (json['serviceFeeIdr'] as num?)?.toInt() ?? 0,
      totalIdr: (json['totalIdr'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      status: json['status'] as String? ?? 'Lunas',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'buyerName': buyerName,
      'shippingAddress': shippingAddress,
      'paymentMethod': paymentMethod.name,
      'items': items.map((item) => item.toJson()).toList(),
      'subtotalIdr': subtotalIdr,
      'serviceFeeIdr': serviceFeeIdr,
      'totalIdr': totalIdr,
      'createdAt': createdAt.toIso8601String(),
      'status': status,
    };
  }
}

