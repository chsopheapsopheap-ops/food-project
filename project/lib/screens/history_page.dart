import 'package:flutter/material.dart';

import '../models/order.dart';
import '../services/database_service.dart';
import '../utils/currency.dart';

/// HistoryPage — every completed order, newest first.
/// (KH) ទំព័រប្រវត្តិ៖ ការបញ្ជាទិញដែលបានបញ្ចប់ទាំងអស់ ថ្មីបំផុតនៅខាងដើម។
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// (EN) Format a date as "25 Oct · 14:32" without extra packages.
  /// (KH) បង្ហាញកាលបរិច្ឆេទជា "25 Oct · 14:32" ដោយមិនប្រើ package បន្ថែម។
  static String formatDateTime(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _months[date.month - 1];
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day $month · $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final orders = DatabaseService.instance.getOrders();

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Order History',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF3E2723),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  orders.isEmpty
                      ? 'No orders yet'
                      : '${orders.length} completed '
                            '${orders.length == 1 ? 'order' : 'orders'}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF9E8B7A),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: orders.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    itemCount: orders.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _buildOrderCard(context, orders[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, Order order) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        // Hide the default ExpansionTile divider lines.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          iconColor: const Color(0xFF6F4E37),
          collapsedIconColor: const Color(0xFFB5A79A),
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.id,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF3E2723),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${formatDateTime(order.createdAt)} · '
                      '${order.paymentMethod} · ${order.cashier}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF9E8B7A),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatRiel(order.total),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF6F4E37),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${order.itemCount} items',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF9E8B7A),
                    ),
                  ),
                ],
              ),
            ],
          ),
          children: [
            const Divider(height: 1, color: Color(0xFFF0E4D6)),
            const SizedBox(height: 12),
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantity} × ${item.product.name}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF3E2723),
                        ),
                      ),
                    ),
                    Text(
                      formatRiel(item.subtotal),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF6F4E37),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Divider(height: 1, color: Color(0xFFF0E4D6)),
            const SizedBox(height: 12),
            _totalRow('Subtotal', order.subtotal),
            const SizedBox(height: 6),
            _totalRow('Tax', order.tax),
            const SizedBox(height: 6),
            _totalRow('Total', order.total, bold: true),
          ],
        ),
      ),
    );
  }

  Widget _totalRow(String label, double amount, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
            color: bold ? const Color(0xFF3E2723) : const Color(0xFF9E8B7A),
          ),
        ),
        Text(
          formatRiel(amount),
          style: TextStyle(
            fontSize: bold ? 14 : 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: bold ? const Color(0xFF6F4E37) : const Color(0xFF3E2723),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(26),
            decoration: const BoxDecoration(
              color: Color(0xFFF1E3D3),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 46,
              color: Color(0xFFB08D6A),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'No orders yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF3E2723),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Completed payments will appear here.',
            style: TextStyle(fontSize: 13, color: Color(0xFF9E8B7A)),
          ),
        ],
      ),
    );
  }
}
