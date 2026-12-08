import 'package:flutter/material.dart';

import '../models/auth_user.dart';
import '../models/cart_item.dart';
import '../models/order_record.dart';
import '../utils/currency_formatter.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({
    required this.user,
    required this.items,
    required this.onConfirmPayment,
    super.key,
  });

  final AuthUser user;
  final List<CartItem> items;
  final Future<OrderRecord> Function(OrderRecord order) onConfirmPayment;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const int _serviceFeeIdr = 2000;

  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  PaymentMethod _selectedMethod = PaymentMethod.qris;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _addressController = TextEditingController(
      text: widget.user.address.isNotEmpty
          ? widget.user.address
          : 'Jl. Gajayana No. 50, Lowokwaru, Malang',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  int get _subtotalIdr =>
      widget.items.fold<int>(0, (sum, item) => sum + item.totalDiscountedIdr);

  int get _totalIdr => _subtotalIdr + _serviceFeeIdr;

  IconData _iconForMethod(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.qris:
        return Icons.qr_code_2_rounded;
      case PaymentMethod.bankTransfer:
        return Icons.account_balance_rounded;
      case PaymentMethod.eWallet:
        return Icons.account_balance_wallet_rounded;
      case PaymentMethod.cod:
        return Icons.local_shipping_rounded;
    }
  }

  Future<void> _processPayment() async {
    final buyerName = _nameController.text.trim();
    final address = _addressController.text.trim();
    if (buyerName.isEmpty || address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lengkapi nama penerima dan alamat pengiriman.'),
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);
    await Future<void>.delayed(const Duration(milliseconds: 650));

    final now = DateTime.now();
    final orderId =
        'RB-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(8)}';

    final order = OrderRecord(
      id: orderId,
      userId: widget.user.id,
      buyerName: buyerName,
      shippingAddress: address,
      paymentMethod: _selectedMethod,
      items: widget.items,
      subtotalIdr: _subtotalIdr,
      serviceFeeIdr: _serviceFeeIdr,
      totalIdr: _totalIdr,
      createdAt: now,
      status: _selectedMethod == PaymentMethod.cod
          ? 'Diproses (COD)'
          : 'Lunas',
    );

    final saved = await widget.onConfirmPayment(order);
    if (!mounted) return;

    setState(() => _isProcessing = false);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFF167C68).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF167C68),
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pembayaran Berhasil!',
              style: TextStyle(
                color: Color(0xFF18332F),
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pesanan ${saved.id} sedang diproses dan dikirim ke alamatmu.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8F5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  _ReceiptLine(
                    label: 'Metode',
                    value: saved.paymentMethod.label,
                  ),
                  const SizedBox(height: 6),
                  _ReceiptLine(label: 'Status', value: saved.status),
                  const SizedBox(height: 6),
                  _ReceiptLine(
                    label: 'Total Bayar',
                    value: CurrencyFormatter.formatIdr(saved.totalIdr),
                    bold: true,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop(true);
              },
              child: const Text('Selesai'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _SectionCard(
            title: 'Data Penerima',
            child: Column(
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Penerima',
                    prefixIcon: Icon(Icons.person_outline, size: 20),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Pengiriman',
                    prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Metode Pembayaran',
            child: Column(
              children: PaymentMethod.values.map((method) {
                final selected = _selectedMethod == method;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _selectedMethod = method),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF167C68).withValues(alpha: 0.08)
                            : const Color(0xFFF7F8F5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF167C68)
                              : const Color(0xFFE3E8E4),
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _iconForMethod(method),
                            color: selected
                                ? const Color(0xFF167C68)
                                : const Color(0xFF56625C),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  method.label,
                                  style: const TextStyle(
                                    color: Color(0xFF18332F),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  method.description,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            selected
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: selected
                                ? const Color(0xFF167C68)
                                : const Color(0xFFA0ABA5),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Produk Dibeli (${widget.items.length})',
            child: Column(
              children: widget.items.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          item.product.thumbnail,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox(
                            width: 48,
                            height: 48,
                            child: ColoredBox(color: Color(0xFFE8EDE8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.product.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF18332F),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${item.quantity}x • ${CurrencyFormatter.formatIdr(item.unitDiscountedIdr)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatIdr(item.totalDiscountedIdr),
                        style: const TextStyle(
                          color: Color(0xFF167C68),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Rincian Pembayaran',
            child: Column(
              children: [
                _ReceiptLine(
                  label: 'Subtotal Produk',
                  value: CurrencyFormatter.formatIdr(_subtotalIdr),
                ),
                const SizedBox(height: 6),
                const _ReceiptLine(label: 'Ongkos Kirim', value: 'Gratis'),
                const SizedBox(height: 6),
                _ReceiptLine(
                  label: 'Biaya Layanan',
                  value: CurrencyFormatter.formatIdr(_serviceFeeIdr),
                ),
                const Divider(height: 20),
                _ReceiptLine(
                  label: 'Total Bayar',
                  value: CurrencyFormatter.formatIdr(_totalIdr),
                  bold: true,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE6EBE7))),
          ),
          child: SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: _isProcessing ? null : _processPayment,
              icon: _isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.lock_outline_rounded),
              label: Text(
                _isProcessing
                    ? 'Memproses Pembayaran...'
                    : 'Bayar ${CurrencyFormatter.formatIdr(_totalIdr)}',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6EBE7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? const Color(0xFF18332F) : const Color(0xFF68716D),
              fontSize: bold ? 14 : 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: bold ? const Color(0xFF167C68) : const Color(0xFF18332F),
            fontSize: bold ? 16 : 13,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

