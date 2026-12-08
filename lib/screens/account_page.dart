import 'package:flutter/material.dart';

import '../models/auth_user.dart';
import '../models/order_record.dart';
import '../utils/currency_formatter.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({
    required this.user,
    required this.orders,
    required this.onLoginPressed,
    required this.onLogoutPressed,
    super.key,
  });

  final AuthUser? user;
  final List<OrderRecord> orders;
  final Future<AuthUser?> Function() onLoginPressed;
  final Future<void> Function() onLogoutPressed;

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} • $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Akun & Transaksi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          if (user == null)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE6EBE7)),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.account_circle_outlined,
                    size: 54,
                    color: Color(0xFF167C68),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Belum Masuk Akun',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Masuk atau daftar akun untuk melakukan pembayaran dan melihat riwayat pesananmu.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final loggedIn = await onLoginPressed();
                        if (loggedIn != null && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Masuk / Daftar'),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF167C68), Color(0xFF0E5346)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    child: Text(
                      user!.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user!.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user!.email,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                          ),
                        ),
                        if (user!.address.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            user!.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      await onLogoutPressed();
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    tooltip: 'Keluar akun',
                    icon: const Icon(Icons.logout_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 22),
          Text(
            'Riwayat Pembayaran (${orders.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          if (orders.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE6EBE7)),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 40,
                    color: Color(0xFF79827D),
                  ),
                  SizedBox(height: 10),
                  Text('Belum ada riwayat transaksi.'),
                ],
              ),
            )
          else
            ...orders.map(
              (order) => Container(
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
                        Expanded(
                          child: Text(
                            order.id,
                            style: const TextStyle(
                              color: Color(0xFF18332F),
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF167C68,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            order.status,
                            style: const TextStyle(
                              color: Color(0xFF167C68),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatDate(order.createdAt)} • ${order.paymentMethod.label}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const Divider(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${order.items.length} jenis produk • ${order.buyerName}',
                            style: const TextStyle(
                              color: Color(0xFF56625C),
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatIdr(order.totalIdr),
                          style: const TextStyle(
                            color: Color(0xFF167C68),
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

