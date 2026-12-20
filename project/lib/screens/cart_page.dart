import 'package:flutter/material.dart';

import '../models/order.dart';
import '../services/database_service.dart';
import '../utils/currency.dart';
import '../widgets/product_card.dart';
import 'payment_page.dart';

/// CartPage — review the current order before paying.
/// (KH) ទំព័រកន្ត្រក៖ ពិនិត្យការបញ្ជាទិញ មុនពេលបង់ប្រាក់។
class CartPage extends StatefulWidget {
  /// (EN) Tells the shell to refresh the cart badge.
  /// (KH) ជូនដំណឹងទៅ shell ដើម្បីធ្វើបច្ចុប្បន្នភាព badge កន្ត្រក។
  final VoidCallback onCartChanged;

  /// (EN) Called after a payment succeeds (switch to the History tab).
  /// (KH) ហៅបន្ទាប់ពីបង់ប្រាក់ជោគជ័យ (ប្តូរទៅ tab History)។
  final VoidCallback onOrderPlaced;

  const CartPage({
    super.key,
    required this.onCartChanged,
    required this.onOrderPlaced,
  });

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final DatabaseService _db = DatabaseService.instance;

  void _refresh() {
    setState(() {});
    widget.onCartChanged();
  }

  void _clearCart() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFFFF8F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Clear cart?'),
        content: const Text('All items will be removed from the order.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _db.clearCart();
              Navigator.of(dialogContext).pop();
              _refresh();
            },
            child: const Text(
              'Clear',
              style: TextStyle(color: Color(0xFFD9534F)),
            ),
          ),
        ],
      ),
    );
  }

  /// (EN) Push the payment screen and switch tabs once the order is paid.
  /// (KH) បើកទំព័របង់ប្រាក់ ហើយប្តូរ tab នៅពេលបង់ប្រាក់រួច។
  Future<void> _goToPayment() async {
    if (_db.isCartEmpty) return;

    final paid = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const PaymentPage()));

    if (paid == true) {
      _refresh();
      widget.onOrderPlaced();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _db.getCart();

    return SafeArea(
      child: Column(
        children: [
          _buildHeader(items.length),
          Expanded(
            child: items.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: items.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _buildCartTile(items[index]),
                  ),
          ),
          if (items.isNotEmpty) _buildSummary(),
        ],
      ),
    );
  }

  Widget _buildHeader(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Cart',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF3E2723),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  count == 0
                      ? 'No items yet'
                      : '$count ${count == 1 ? 'item' : 'items'} in the cart',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF9E8B7A),
                  ),
                ),
              ],
            ),
          ),
          if (count > 0)
            TextButton.icon(
              onPressed: _clearCart,
              icon: const Icon(Icons.delete_outline_rounded, size: 17),
              label: const Text('Clear'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFD9534F),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCartTile(CartItem item) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 64,
              height: 64,
              child: ProductImage(
                assetName: item.product.assetName,
                imageUrl: item.product.imageUrl,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3E2723),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${formatRiel(item.product.price)} each',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF9E8B7A),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _stepperButton(Icons.remove_rounded, () {
                      _db.decreaseQuantity(item.product.id);
                      _refresh();
                    }),
                    SizedBox(
                      width: 30,
                      child: Text(
                        '${item.quantity}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF3E2723),
                        ),
                      ),
                    ),
                    _stepperButton(Icons.add_rounded, () {
                      _db.increaseQuantity(item.product.id);
                      _refresh();
                    }),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatRiel(item.subtotal),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF6F4E37),
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  _db.removeFromCart(item.product.id);
                  _refresh();
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: Color(0xFFB5A79A),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepperButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: const Color(0xFFF1E3D3),
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(icon, size: 16, color: const Color(0xFF6F4E37)),
        ),
      ),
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
              Icons.shopping_bag_outlined,
              size: 48,
              color: Color(0xFFB08D6A),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Your cart is empty',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF3E2723),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap the Menu tab to add some dishes.',
            style: TextStyle(fontSize: 13, color: Color(0xFF9E8B7A)),
          ),
        ],
      ),
    );
  }

  /// (EN) Sticky bottom summary with totals and the checkout button.
  /// (KH) ផ្នែកសង្ខេបខាងក្រោម បង្ហាញតម្លៃសរុប និងប៊ូតុងបង់ប្រាក់។
  Widget _buildSummary() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          _summaryRow('Subtotal', _db.cartSubtotal),
          const SizedBox(height: 8),
          _summaryRow(
            'Tax (${(DatabaseService.taxRate * 100).toStringAsFixed(0)}%)',
            _db.cartTax,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFFF0E4D6)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF3E2723),
                ),
              ),
              Text(
                formatRiel(_db.cartTotal),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF6F4E37),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _goToPayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6F4E37),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Proceed to Payment',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF9E8B7A)),
        ),
        Text(
          formatRiel(value),
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF3E2723),
          ),
        ),
      ],
    );
  }
}
