import 'package:flutter/material.dart';

import '../models/order.dart';
import '../services/database_service.dart';
import '../utils/currency.dart';

/// ReportsPage — sales analytics for the owner.
/// (KH) ទំព័ររបាយការណ៍៖ ស្ថិតិលក់សម្រាប់ម្ចាស់ហាង។
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  static const _periods = ['Today', 'Last 7 days', 'This month'];
  String _selectedPeriod = 'Last 7 days';

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = switch (_selectedPeriod) {
      'Today' => today,
      'This month' => DateTime(now.year, now.month),
      _ => today.subtract(const Duration(days: 6)),
    };
    final orders = DatabaseService.instance
        .getOrders()
        .where(
          (order) =>
              !order.createdAt.isBefore(start) && !order.createdAt.isAfter(now),
        )
        .toList();
    final revenue = orders.fold(0.0, (sum, order) => sum + order.total);
    final itemCount = orders.fold(0, (sum, order) => sum + order.itemCount);
    final averageOrder = orders.isEmpty ? 0.0 : revenue / orders.length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        children: [
          const Text(
            'Sales report',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF3E2723),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Track completed orders and money collected.',
            style: TextStyle(fontSize: 13, color: Color(0xFF9E8B7A)),
          ),
          const SizedBox(height: 18),
          _buildTopActions(),
          const SizedBox(height: 18),
          _buildRevenueCard(revenue, orders.length, itemCount),
          const SizedBox(height: 12),
          _buildKpiRow(averageOrder, itemCount),
          const SizedBox(height: 20),
          _buildSalesChartSection(orders, now),
          const SizedBox(height: 20),
          _buildSalesTable(orders),
          const SizedBox(height: 20),
          _buildProductBreakdown(orders),
          const SizedBox(height: 20),
          _buildRecentOrders(orders),
        ],
      ),
    );
  }

  Widget _buildTopActions() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedPeriod,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF9E8B7A),
          ),
          items: _periods
              .map(
                (period) =>
                    DropdownMenuItem(value: period, child: Text(period)),
              )
              .toList(),
          onChanged: (period) {
            if (period != null) setState(() => _selectedPeriod = period);
          },
        ),
      ),
    );
  }

  Widget _buildRevenueCard(double revenue, int orderCount, int itemCount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF6F4E37),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TOTAL COLLECTED',
            style: TextStyle(
              color: Color(0xFFE9D8C6),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _money(revenue),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$orderCount ${orderCount == 1 ? 'order' : 'orders'} · '
            '$itemCount ${itemCount == 1 ? 'item' : 'items'} · $_selectedPeriod',
            style: const TextStyle(color: Color(0xFFE9D8C6), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiRow(double averageOrder, int itemCount) {
    return Row(
      children: [
        Expanded(
          child: _buildKpiCard(
            label: 'Average order',
            value: _money(averageOrder),
            icon: Icons.receipt_long_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildKpiCard(
            label: 'Items sold',
            value: itemCount.toString(),
            icon: Icons.restaurant_outlined,
          ),
        ),
      ],
    );
  }

  Widget _buildKpiCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: const Color(0xFFC58B3F)),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: Color(0xFF3E2723),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF9E8B7A)),
          ),
        ],
      ),
    );
  }

  String _money(double amount) => formatRiel(amount);

  Widget _buildSalesChartSection(List<Order> orders, DateTime now) {
    final buckets = <_SalesBucket>[];
    if (_selectedPeriod == 'Today') {
      for (var offset = 7; offset >= 0; offset--) {
        final hour = DateTime(now.year, now.month, now.day, now.hour - offset);
        final nextHour = hour.add(const Duration(hours: 1));
        final amount = orders
            .where(
              (order) =>
                  !order.createdAt.isBefore(hour) &&
                  order.createdAt.isBefore(nextHour),
            )
            .fold(0.0, (sum, order) => sum + order.total);
        final hourLabel = hour.hour % 12 == 0 ? 12 : hour.hour % 12;
        buckets.add(
          _SalesBucket('$hourLabel${hour.hour < 12 ? 'a' : 'p'}', amount),
        );
      }
    } else if (_selectedPeriod == 'This month') {
      final monthStart = DateTime(now.year, now.month);
      final nextMonth = DateTime(now.year, now.month + 1);
      for (
        var start = monthStart;
        start.isBefore(nextMonth);
        start = start.add(const Duration(days: 7))
      ) {
        final end = start.add(const Duration(days: 7));
        final amount = orders
            .where(
              (order) =>
                  !order.createdAt.isBefore(start) &&
                  order.createdAt.isBefore(end),
            )
            .fold(0.0, (sum, order) => sum + order.total);
        buckets.add(_SalesBucket('W${buckets.length + 1}', amount));
      }
    } else {
      final today = DateTime(now.year, now.month, now.day);
      for (var offset = 6; offset >= 0; offset--) {
        final day = today.subtract(Duration(days: offset));
        final amount = orders
            .where(
              (order) =>
                  order.createdAt.year == day.year &&
                  order.createdAt.month == day.month &&
                  order.createdAt.day == day.day,
            )
            .fold(0.0, (sum, order) => sum + order.total);
        buckets.add(_SalesBucket('${day.month}/${day.day}', amount));
      }
    }
    final maxAmount = buckets.fold<double>(
      0,
      (max, bucket) => bucket.amount > max ? bucket.amount : max,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sales trend',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF3E2723),
            ),
          ),
          const SizedBox(height: 16),
          if (orders.isEmpty)
            const Text(
              'Paid orders in this period will appear here.',
              style: TextStyle(fontSize: 12, color: Color(0xFF9E8B7A)),
            )
          else
            SizedBox(
              height: 146,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: buckets.map((bucket) {
                  final barHeight = maxAmount == 0
                      ? 3.0
                      : (bucket.amount / maxAmount * 88)
                            .clamp(3.0, 88.0)
                            .toDouble();
                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          formatRiel(bucket.amount),
                          style: const TextStyle(
                            fontSize: 9,
                            color: Color(0xFF9E8B7A),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          height: barHeight,
                          width: 18,
                          decoration: BoxDecoration(
                            color: const Color(0xFFC58B3F),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          bucket.label,
                          style: const TextStyle(
                            fontSize: 9,
                            color: Color(0xFF9E8B7A),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSalesTable(List<Order> orders) {
    final subtotal = orders.fold(0.0, (sum, order) => sum + order.subtotal);
    final tax = orders.fold(0.0, (sum, order) => sum + order.tax);
    final total = orders.fold(0.0, (sum, order) => sum + order.total);
    final itemCount = orders.fold(0, (sum, order) => sum + order.itemCount);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _TableHeaderText('Money breakdown'),
            ),
          ),
          _buildReportRow('Completed orders', orders.length.toString()),
          _buildReportRow('Items sold', itemCount.toString()),
          _buildReportRow('Items subtotal', _money(subtotal)),
          _buildReportRow('Tax collected', _money(tax)),
          const Divider(height: 20, color: Color(0xFFF0E4D6)),
          _buildReportRow('Total collected', _money(total), isTotal: true),
        ],
      ),
    );
  }

  Widget _buildReportRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: isTotal ? 14 : 12,
                fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500,
                color: const Color(0xFF3E2723),
              ),
            ),
          ),
          Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isTotal ? 15 : 12,
              fontWeight: isTotal ? FontWeight.w900 : FontWeight.w700,
              color: isTotal
                  ? const Color(0xFF6F4E37)
                  : const Color(0xFF3E2723),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductBreakdown(List<Order> orders) {
    final names = <int, String>{};
    final quantities = <int, int>{};
    final totals = <int, double>{};
    for (final order in orders) {
      for (final item in order.items) {
        final id = item.product.id;
        names[id] = item.product.name;
        quantities[id] = (quantities[id] ?? 0) + item.quantity;
        totals[id] = (totals[id] ?? 0) + item.subtotal;
      }
    }
    final productIds = totals.keys.toList()
      ..sort((a, b) => totals[b]!.compareTo(totals[a]!));

    return _sectionCard(
      title: 'Products sold',
      child: productIds.isEmpty
          ? const _ReportEmptyMessage('No products sold in this period.')
          : Column(
              children: productIds.take(5).map((id) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              names[id]!,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF3E2723),
                              ),
                            ),
                            Text(
                              '${quantities[id]} sold',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF9E8B7A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        _money(totals[id]!),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF6F4E37),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildRecentOrders(List<Order> orders) {
    return _sectionCard(
      title: 'Order amounts',
      child: orders.isEmpty
          ? const _ReportEmptyMessage('Paid orders will appear here.')
          : Column(
              children: orders.take(10).map((order) {
                final itemNames = order.items
                    .map((item) => '${item.quantity} × ${item.product.name}')
                    .join(', ');
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.receipt_long_outlined,
                        size: 18,
                        color: Color(0xFFC58B3F),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.id,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF3E2723),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              itemNames,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF9E8B7A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _money(order.total),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF6F4E37),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF3E2723),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _TableHeaderText extends StatelessWidget {
  final String text;
  const _TableHeaderText(this.text);
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: Color(0xFF3E2723),
      ),
    );
  }
}

class _SalesBucket {
  final String label;
  final double amount;

  const _SalesBucket(this.label, this.amount);
}

class _ReportEmptyMessage extends StatelessWidget {
  final String message;

  const _ReportEmptyMessage(this.message);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        message,
        style: const TextStyle(fontSize: 12, color: Color(0xFF9E8B7A)),
      ),
    );
  }
}
