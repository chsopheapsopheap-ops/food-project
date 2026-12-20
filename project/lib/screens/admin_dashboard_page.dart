import 'package:flutter/material.dart';

import '../models/order.dart';
import '../models/user.dart';
import '../services/database_service.dart';
import '../utils/currency.dart';
import 'admin_tools_page.dart';

String _customerKey(Order order) {
  final phone = order.customerPhone.trim().toLowerCase();
  if (phone.isNotEmpty) return 'phone:$phone';
  return 'name:${order.customerName.trim().toLowerCase()}';
}

/// Admin overview shaped around sales KPIs and recent orders.
/// (KH) ទិដ្ឋភាព admin បង្ហាញស្ថិតិលក់ និងការបញ្ជាទិញថ្មីៗ។
class AdminDashboardPage extends StatelessWidget {
  final User? user;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenReports;
  final VoidCallback onLogout;
  final ValueChanged<AdminTool> onOpenTool;

  const AdminDashboardPage({
    super.key,
    required this.user,
    required this.onOpenOrders,
    required this.onOpenReports,
    required this.onLogout,
    required this.onOpenTool,
  });

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService.instance;
    final orders = db.getOrders();
    final sold = orders.fold(0, (sum, order) => sum + order.itemCount);
    final customers = orders
        .where((order) => order.customerName.trim().isNotEmpty)
        .map(_customerKey)
        .toSet()
        .length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          // (KH) បដិការណ៍ក្បាលដែលមានពណ៌ថ្នមៗសម្រាប់ផ្ទាំងគ្រប់គ្រង admin។
          Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 12, 22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6F4E37), Color(0xFF9A6841)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x226F4E37),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Khmer Eats Admin',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Welcome back, ${user?.name ?? 'Admin'}',
                        style: const TextStyle(
                          color: Color(0xFFFFE8C7),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x55FFFFFF)),
                  ),
                  child: const Text(
                    'ADMIN',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Log out',
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Sales Overview',
            style: TextStyle(
              color: Color(0xFF3E2723),
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.6,
            children: [
              _MetricCard(
                label: 'Total Income',
                value: formatRiel(db.totalRevenue),
                icon: Icons.account_balance_wallet_rounded,
                color: const Color(0xFF66804D),
              ),
              _MetricCard(
                label: 'Total Orders',
                value: '${orders.length}',
                icon: Icons.receipt_long_rounded,
                color: const Color(0xFFC58B3F),
              ),
              _MetricCard(
                label: 'Items Sold',
                value: '$sold',
                icon: Icons.restaurant_rounded,
                color: const Color(0xFF9A6841),
              ),
              _MetricCard(
                label: 'Customers',
                value: '$customers',
                icon: Icons.groups_rounded,
                color: const Color(0xFF89715D),
              ),
            ],
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent Customer Orders',
                  style: TextStyle(
                    color: Color(0xFF3E2723),
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton(
                onPressed: onOpenOrders,
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _RecentOrders(orders: orders.take(5).toList()),
          const SizedBox(height: 25),
          const Text(
            'Management',
            style: TextStyle(
              color: Color(0xFF3E2723),
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 11,
            crossAxisSpacing: 11,
            childAspectRatio: 2.35,
            children: [
              _ManagementTile(
                title: 'Order Management',
                icon: Icons.receipt_long_rounded,
                onTap: onOpenOrders,
              ),
              _ManagementTile(
                title: 'Sales Report',
                icon: Icons.bar_chart_rounded,
                onTap: onOpenReports,
              ),
              _ManagementTile(
                title: 'Product Management',
                icon: Icons.restaurant_menu_rounded,
                onTap: () => onOpenTool(AdminTool.products),
              ),
              _ManagementTile(
                title: 'Inventory Management',
                icon: Icons.inventory_2_rounded,
                onTap: () => onOpenTool(AdminTool.inventory),
              ),
              _ManagementTile(
                title: 'Customer Management',
                icon: Icons.groups_rounded,
                onTap: () => onOpenTool(AdminTool.customers),
              ),
              _ManagementTile(
                title: 'Expense Management',
                icon: Icons.payments_rounded,
                onTap: () => onOpenTool(AdminTool.expenses),
              ),
              _ManagementTile(
                title: 'Profit Report',
                icon: Icons.trending_up_rounded,
                onTap: () => onOpenTool(AdminTool.profit),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A3E2723),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF9E8B7A),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentOrders extends StatelessWidget {
  final List<Order> orders;

  const _RecentOrders({required this.orders});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'Completed orders will appear here.',
          style: TextStyle(color: Color(0xFF9E8B7A), fontSize: 13),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A3E2723),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(15, 14, 15, 10),
            child: Row(
              children: [
                Expanded(flex: 3, child: _TableHeading('Customer')),
                Expanded(flex: 3, child: _TableHeading('Dish')),
                Expanded(child: _TableHeading('Qty', align: TextAlign.center)),
                Expanded(
                  flex: 2,
                  child: _TableHeading('Total', align: TextAlign.right),
                ),
              ],
            ),
          ),
          for (var i = 0; i < orders.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 15, endIndent: 15),
            _OrderRow(order: orders[i]),
          ],
        ],
      ),
    );
  }
}

class _TableHeading extends StatelessWidget {
  final String text;
  final TextAlign align;

  const _TableHeading(this.text, {this.align = TextAlign.left});

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: const TextStyle(
      color: Color(0xFF9E8B7A),
      fontSize: 11,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _OrderRow extends StatelessWidget {
  final Order order;

  const _OrderRow({required this.order});

  @override
  Widget build(BuildContext context) {
    final name = order.customerName.trim().isEmpty
        ? 'Walk-in'
        : order.customerName;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              order.cashier,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF3E2723),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF6F4E37), fontSize: 11.5),
            ),
          ),
          Expanded(
            child: Text(
              '${order.itemCount}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF3E2723), fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                formatRiel(order.total),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: Color(0xFF66804D),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManagementTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _ManagementTile({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 19, color: const Color(0xFF9A6841)),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF513A2D),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Color(0xFFB5A79A),
            ),
          ],
        ),
      ),
    ),
  );
}
