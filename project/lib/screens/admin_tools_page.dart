import 'package:flutter/material.dart';

import '../models/order.dart';
import '../models/product.dart';
import '../services/admin_data_service.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../utils/currency.dart';

enum AdminTool { products, inventory, customers, expenses, profit }

/// Admin-only management tools.
/// (KH) ឧបករណ៍គ្រប់គ្រងដែលអាចប្រើបានសម្រាប់ admin ប៉ុណ្ណោះ។
class AdminToolsPage extends StatefulWidget {
  final AdminTool tool;

  const AdminToolsPage({super.key, required this.tool});

  @override
  State<AdminToolsPage> createState() => _AdminToolsPageState();
}

class _AdminToolsPageState extends State<AdminToolsPage> {
  final _db = DatabaseService.instance;
  final _adminData = AdminDataService.instance;

  @override
  void initState() {
    super.initState();
    // Listen to admin data changes and rebuild on the next frame so we never
    // call setState during a build or while a dialog route is disposing.
    // (KH) ស្តាប់ការផ្លាស់ប្តូរទិន្នន័យ admin ហើយ rebuild នៅ frame បន្ទាប់
    // ដើម្បីកុំឱ្យ setState កើតឡើងខណៈកំពុង build ឬកំពុងបិទ dialog។
    _adminData.addListener(_onAdminDataChanged);
  }

  @override
  void dispose() {
    _adminData.removeListener(_onAdminDataChanged);
    super.dispose();
  }

  void _onAdminDataChanged() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  String get _title => switch (widget.tool) {
    AdminTool.products => 'Product Management',
    AdminTool.inventory => 'Inventory Management',
    AdminTool.customers => 'Customer Management',
    AdminTool.expenses => 'Expense Management',
    AdminTool.profit => 'Profit Report',
  };

  @override
  Widget build(BuildContext context) {
    if (AuthService.instance.currentUser?.role.toLowerCase() != 'admin') {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin access only')),
        body: const Center(
          child: Text('This page is only available to admins.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      floatingActionButton: switch (widget.tool) {
        AdminTool.products => _addButton('Add product', () => _editProduct()),
        AdminTool.inventory => _addButton('Add stock item', () => _editStock()),
        AdminTool.expenses => _addButton('Record expense', () => _addExpense()),
        _ => null,
      },
      body: switch (widget.tool) {
        AdminTool.products => _buildProducts(),
        AdminTool.inventory => _buildInventory(),
        AdminTool.customers => _buildCustomers(),
        AdminTool.expenses => _buildExpenses(),
        AdminTool.profit => _buildProfit(),
      },
    );
  }

  Widget _addButton(String label, VoidCallback onPressed) =>
      FloatingActionButton.extended(
        onPressed: onPressed,
        backgroundColor: const Color(0xFF6F4E37),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(label),
      );

  Widget _buildProducts() {
    final products = _db.getProducts();
    if (products.isEmpty) return _emptyState('No products in the menu yet.');
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 90),
      itemCount: products.length,
      separatorBuilder: (context, index) => const SizedBox(height: 9),
      itemBuilder: (context, index) {
        final product = products[index];
        return _AdminCard(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 3,
            ),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFF1E5D8),
              child: Icon(Icons.restaurant_rounded, color: Color(0xFF6F4E37)),
            ),
            title: Text(
              product.name,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF3E2723),
              ),
            ),
            subtitle: Text(
              '${product.category} · ${formatRiel(product.price)}',
              style: const TextStyle(color: Color(0xFF9E8B7A)),
            ),
            trailing: Wrap(
              spacing: 0,
              children: [
                IconButton(
                  tooltip: 'Edit product',
                  onPressed: () => _editProduct(product),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: Color(0xFF6F4E37),
                  ),
                ),
                IconButton(
                  tooltip: 'Delete product',
                  onPressed: () => _deleteProduct(product),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Color(0xFFD16A55),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInventory() {
    final items = _adminData.stock;
    if (items.isEmpty) {
      return _emptyState('Add ingredients and supplies to track stock.');
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 90),
      itemCount: items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 9),
      itemBuilder: (context, index) {
        final item = items[index];
        return _AdminCard(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 3,
            ),
            leading: CircleAvatar(
              backgroundColor: item.isLow
                  ? const Color(0xFFFFE8DC)
                  : const Color(0xFFEAF3E8),
              child: Icon(
                item.isLow
                    ? Icons.warning_amber_rounded
                    : Icons.inventory_2_rounded,
                color: item.isLow
                    ? const Color(0xFFBD674B)
                    : const Color(0xFF66804D),
              ),
            ),
            title: Text(
              item.name,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF3E2723),
              ),
            ),
            subtitle: Text(
              '${_quantity(item.quantity)} ${item.unit} · Low at ${_quantity(item.lowStockAt)} ${item.unit}',
              style: TextStyle(
                color: item.isLow
                    ? const Color(0xFFBD674B)
                    : const Color(0xFF9E8B7A),
              ),
            ),
            trailing: Wrap(
              spacing: 0,
              children: [
                IconButton(
                  tooltip: 'Edit stock',
                  onPressed: () => _editStock(item),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: Color(0xFF6F4E37),
                  ),
                ),
                IconButton(
                  tooltip: 'Delete stock item',
                  onPressed: () => _adminData.deleteStockItem(item.id),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Color(0xFFD16A55),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomers() {
    final records = <String, _CustomerRecord>{};
    for (final order in _db.getOrders()) {
      final name = order.customerName.trim();
      if (name.isEmpty) continue;
      final phone = order.customerPhone.trim();
      final key = phone.isEmpty
          ? 'name:${name.toLowerCase()}'
          : 'phone:${phone.toLowerCase()}';
      records
          .putIfAbsent(key, () => _CustomerRecord(name: name, phone: phone))
          .orders
          .add(order);
    }
    final customers = records.values.toList();
    if (customers.isEmpty) {
      return _emptyState(
        'Customer profiles will appear after a name is added at checkout.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      itemCount: customers.length,
      separatorBuilder: (context, index) => const SizedBox(height: 9),
      itemBuilder: (context, index) {
        final customer = customers[index];
        final spent = customer.orders.fold(
          0.0,
          (sum, order) => sum + order.total,
        );
        return _AdminCard(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 5,
            ),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFF1E5D8),
              child: Icon(Icons.person_rounded, color: Color(0xFF6F4E37)),
            ),
            title: Text(
              customer.name,
              style: const TextStyle(
                color: Color(0xFF3E2723),
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: Text(
              [
                if (customer.phone.isNotEmpty) customer.phone,
                '${customer.orders.length} orders · ${formatRiel(spent)}',
              ].join('\n'),
              style: const TextStyle(color: Color(0xFF9E8B7A), height: 1.5),
            ),
            isThreeLine: customer.phone.isNotEmpty,
          ),
        );
      },
    );
  }

  Widget _buildExpenses() {
    final expenses = _adminData.expenses;
    if (expenses.isEmpty) return _emptyState('No expenses recorded yet.');
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 90),
      itemCount: expenses.length,
      separatorBuilder: (context, index) => const SizedBox(height: 9),
      itemBuilder: (context, index) {
        final expense = expenses[index];
        return _AdminCard(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 3,
            ),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFFFE8DC),
              child: Icon(Icons.payments_rounded, color: Color(0xFFBD674B)),
            ),
            title: Text(
              expense.title,
              style: const TextStyle(
                color: Color(0xFF3E2723),
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: Text(_date(expense.createdAt)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatRiel(expense.amount),
                  style: const TextStyle(
                    color: Color(0xFFBD674B),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete expense',
                  onPressed: () => _adminData.deleteExpense(expense.id),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Color(0xFFD16A55),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfit() {
    final revenue = _db.totalRevenue;
    final expenses = _adminData.totalExpenses;
    final profit = revenue - expenses;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6F4E37), Color(0xFF9A6841)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Estimated Net Profit',
                style: TextStyle(color: Color(0xFFFFE8C7), fontSize: 13),
              ),
              const SizedBox(height: 10),
              Text(
                formatRiel(profit),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'All-time sales minus recorded expenses',
                style: TextStyle(color: Color(0xFFE9D7C4), fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _summaryRow('Total income', revenue, const Color(0xFF66804D)),
        const SizedBox(height: 10),
        _summaryRow('Recorded expenses', expenses, const Color(0xFFBD674B)),
        const SizedBox(height: 10),
        _summaryRow(
          'Completed orders',
          _db.getOrders().length.toDouble(),
          const Color(0xFF9A6841),
          count: true,
        ),
        const SizedBox(height: 18),
        const Text(
          'Profit is an estimate based on recorded expenses. Add all shop costs for a more complete report.',
          style: TextStyle(color: Color(0xFF9E8B7A), fontSize: 12, height: 1.5),
        ),
      ],
    );
  }

  Widget _summaryRow(
    String label,
    double amount,
    Color color, {
    bool count = false,
  }) => _AdminCard(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF705B4A),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            count ? amount.toInt().toString() : formatRiel(amount),
            style: TextStyle(color: color, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    ),
  );

  Future<void> _editProduct([Product? existing]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final description = TextEditingController(
      text: existing?.description ?? '',
    );
    final price = TextEditingController(
      text: existing == null ? '' : existing.price.round().toString(),
    );
    final category = TextEditingController(
      text: existing?.category ?? 'Main Dishes',
    );
    final errors = <String, String?>{};

    bool validate() {
      errors.clear();
      if (name.text.trim().isEmpty) errors['name'] = 'Required';
      final priceValue = double.tryParse(price.text.trim());
      if (priceValue == null || priceValue < 0) {
        errors['price'] = 'Enter a valid amount';
      }
      if (category.text.trim().isEmpty) errors['category'] = 'Required';
      return errors.isEmpty;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add product' : 'Edit product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _input(name, 'Product name', errorText: errors['name']),
                const SizedBox(height: 10),
                _input(description, 'Description'),
                const SizedBox(height: 10),
                _input(
                  price,
                  'Price in Riel',
                  numeric: true,
                  errorText: errors['price'],
                ),
                const SizedBox(height: 10),
                _input(category, 'Category', errorText: errors['category']),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (validate()) {
                  Navigator.pop(dialogContext, true);
                } else {
                  setDialogState(() {});
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (result == true && mounted) {
      final title = name.text.trim();
      await _db.saveProduct(
        Product(
          id: existing?.id ?? _db.nextProductId,
          name: title,
          description: description.text.trim(),
          price: double.parse(price.text.trim()),
          category: category.text.trim(),
          assetName: DatabaseService.assetFor(title),
        ),
      );
      setState(() {});
    }
    name.dispose();
    description.dispose();
    price.dispose();
    category.dispose();
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await _confirmDelete('Delete ${product.name}?');
    if (confirmed == true) {
      await _db.deleteProduct(product.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _editStock([StockItem? existing]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final quantity = TextEditingController(
      text: existing == null ? '' : _quantity(existing.quantity),
    );
    final unit = TextEditingController(text: existing?.unit ?? 'kg');
    final threshold = TextEditingController(
      text: existing == null ? '5' : _quantity(existing.lowStockAt),
    );
    final errors = <String, String?>{};

    bool validate() {
      errors.clear();
      if (name.text.trim().isEmpty) errors['name'] = 'Required';
      final qty = double.tryParse(quantity.text.trim());
      if (qty == null || qty < 0) errors['quantity'] = 'Enter a valid amount';
      if (unit.text.trim().isEmpty) errors['unit'] = 'Required';
      final thr = double.tryParse(threshold.text.trim());
      if (thr == null || thr < 0) errors['threshold'] = 'Enter a valid amount';
      return errors.isEmpty;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add stock item' : 'Edit stock item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _input(name, 'Ingredient or supply', errorText: errors['name']),
                const SizedBox(height: 10),
                _input(
                  quantity,
                  'Quantity',
                  numeric: true,
                  errorText: errors['quantity'],
                ),
                const SizedBox(height: 10),
                _input(
                  unit,
                  'Unit (kg, pcs, bottles...)',
                  errorText: errors['unit'],
                ),
                const SizedBox(height: 10),
                _input(
                  threshold,
                  'Low stock alert at',
                  numeric: true,
                  errorText: errors['threshold'],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (validate()) {
                  Navigator.pop(dialogContext, true);
                } else {
                  setDialogState(() {});
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result == true && mounted) {
      final item = StockItem(
        id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: name.text.trim(),
        quantity: double.parse(quantity.text.trim()),
        unit: unit.text.trim(),
        lowStockAt: double.parse(threshold.text.trim()),
      );
      await _adminData.saveStockItem(item);
    }
    name.dispose();
    quantity.dispose();
    unit.dispose();
    threshold.dispose();
  }

  Future<void> _addExpense() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    final errors = <String, String?>{};

    bool validate() {
      errors.clear();
      if (title.text.trim().isEmpty) errors['title'] = 'Required';
      final value = double.tryParse(amount.text.trim());
      if (value == null || value < 0) errors['amount'] = 'Enter a valid amount';
      return errors.isEmpty;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Record expense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _input(title, 'Expense name', errorText: errors['title']),
              const SizedBox(height: 10),
              _input(
                amount,
                'Amount in Riel',
                numeric: true,
                errorText: errors['amount'],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (validate()) {
                  Navigator.pop(dialogContext, true);
                } else {
                  setDialogState(() {});
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result == true && mounted) {
      await _adminData.addExpense(
        title.text.trim(),
        double.parse(amount.text.trim()),
      );
    }
    title.dispose();
    amount.dispose();
  }

  Widget _input(
    TextEditingController controller,
    String label, {
    bool numeric = false,
    String? errorText,
  }) => TextField(
    controller: controller,
    keyboardType: numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
    decoration: InputDecoration(
      labelText: label,
      errorText: errorText,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    ),
  );

  Future<bool?> _confirmDelete(String message) => showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Please confirm'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  Widget _emptyState(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Color(0xFF9E8B7A)),
      ),
    ),
  );

  String _quantity(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();

  String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}

class _AdminCard extends StatelessWidget {
  final Widget child;

  const _AdminCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      boxShadow: const [
        BoxShadow(
          color: Color(0x083E2723),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

class _CustomerRecord {
  final String name;
  final String phone;
  final List<Order> orders = [];

  _CustomerRecord({required this.name, required this.phone});
}
