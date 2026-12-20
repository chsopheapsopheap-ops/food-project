import 'package:flutter/material.dart';

import '../models/order.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../utils/currency.dart';

/// PaymentPage — choose a payment method and close the order.
/// (KH) ទំព័របង់ប្រាក់៖ ជ្រើសរើសវិធីបង់ប្រាក់ ហើយបញ្ចប់ការបញ្ជាទិញ។
class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

/// Small helper describing one payment option.
/// (KH) ជំនួយការតូច ពិពណ៌នាវិធីបង់ប្រាក់មួយ។
class _PaymentMethod {
  final String name;
  final String subtitle;
  final IconData icon;

  const _PaymentMethod(this.name, this.subtitle, this.icon);
}

class _PaymentPageState extends State<PaymentPage> {
  final DatabaseService _db = DatabaseService.instance;
  final TextEditingController _cashController = TextEditingController();
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _customerPhoneController =
      TextEditingController();

  static const List<_PaymentMethod> _methods = [
    _PaymentMethod('Cash', 'Pay with banknotes', Icons.payments_outlined),
    _PaymentMethod(
      'Credit / Debit Card',
      'Visa, Mastercard, UnionPay',
      Icons.credit_card_rounded,
    ),
    _PaymentMethod('KHQR / ABA', 'Scan the QR code', Icons.qr_code_2_rounded),
  ];

  int _selectedMethod = 0;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill the tendered amount with the exact total for faster checkout.
    _cashController.text = _db.cartTotal.round().toString();
    _cashController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _cashController.dispose();
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    super.dispose();
  }

  /// (EN) Cash received; invalid or empty input is treated as 0.
  /// (KH) សាច់ប្រាក់ទទួលបាន បើបញ្ចូលមិនត្រឹមត្រូវ គិតជា 0។
  double get _tendered => double.tryParse(_cashController.text.trim()) ?? 0;

  double get _change => _tendered - _db.cartTotal;

  /// (EN) Save the order, show a receipt dialog, then pop back with `true`.
  /// (KH) រក្សាទុកការបញ្ជាទិញ បង្ហាញបង្កាន់ដៃ រួចត្រលប់ទៅវិញជាមួយ `true`។
  Future<void> _confirmPayment() async {
    final isCash = _selectedMethod == 0;

    if (isCash && _tendered < _db.cartTotal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not enough cash received'),
          backgroundColor: Color(0xFFD9534F),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    final Order order = _db.checkout(
      paymentMethod: _methods[_selectedMethod].name,
      // Remember which signed-in user took this order.
      cashier: AuthService.instance.currentUser?.name ?? 'Cashier',
      userEmail: AuthService.instance.currentUser?.email ?? '',
      customerName: _customerNameController.text,
      customerPhone: _customerPhoneController.text,
    );

    // NOTE: no setState here — the cart is now empty, so rebuilding would show
    // a 0 ៛ summary behind the receipt dialog. The button stays disabled.
    if (!mounted) return;
    await _showReceipt(order, isCash: isCash);
  }

  Future<void> _showReceipt(Order order, {required bool isCash}) {
    // NOTE: read the change from the saved order — the cart is already empty.
    final change = _tendered - order.total;

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFFFF8F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFFE8F3EC),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Color(0xFF4C8577),
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Payment successful',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF3E2723),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              order.id,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF9E8B7A)),
            ),
            if (order.customerName.isNotEmpty) ...[
              const SizedBox(height: 8),
              _receiptRow('Customer', order.customerName),
            ],
            const SizedBox(height: 18),
            _receiptRow('Method', order.paymentMethod),
            const SizedBox(height: 8),
            _receiptRow('Items', '${order.itemCount}'),
            const SizedBox(height: 8),
            _receiptRow('Total', formatRiel(order.total)),
            if (isCash) ...[
              const SizedBox(height: 8),
              _receiptRow('Cash received', formatRiel(_tendered)),
              const SizedBox(height: 8),
              _receiptRow('Change', formatRiel(change)),
            ],
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6F4E37),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Color(0xFF9E8B7A)),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF3E2723),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF8F0),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF3E2723),
        title: const Text(
          'Payment',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
        children: [
          _buildOrderSummary(),
          const SizedBox(height: 22),
          _buildCustomerFields(),
          const SizedBox(height: 22),
          const Text(
            'Payment method',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF3E2723),
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(_methods.length, _buildMethodTile),
          if (_selectedMethod == 0) ...[
            const SizedBox(height: 18),
            _buildCashSection(),
          ],
          const SizedBox(height: 26),
          _buildConfirmButton(),
        ],
      ),
    );
  }

  Widget _buildCustomerFields() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Customer details (optional)',
            style: TextStyle(
              color: Color(0xFF3E2723),
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 11),
          TextField(
            controller: _customerNameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Customer name',
              prefixIcon: const Icon(Icons.person_outline_rounded),
              filled: true,
              fillColor: const Color(0xFFFFF8F0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
          const SizedBox(height: 9),
          TextField(
            controller: _customerPhoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              hintText: 'Phone number',
              prefixIcon: const Icon(Icons.phone_outlined),
              filled: true,
              fillColor: const Color(0xFFFFF8F0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
        ],
      ),
    );
  }

  /// (EN) Card showing the amount that will be charged.
  /// (KH) កាតបង្ហាញចំនួនទឹកប្រាក់ដែលត្រូវបង់។
  Widget _buildOrderSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6F4E37), Color(0xFF4A3226)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          const Text(
            'Amount due',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            formatRiel(_db.cartTotal),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_db.cartItemCount} items · Subtotal ${formatRiel(_db.cartSubtotal)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              Text(
                'Tax ${formatRiel(_db.cartTax)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMethodTile(int index) {
    final method = _methods[index];
    final selected = index == _selectedMethod;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: selected ? const Color(0xFFF1E3D3) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => setState(() => _selectedMethod = index),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? const Color(0xFF6F4E37)
                    : const Color(0xFFF0E4D6),
                width: 1.6,
              ),
            ),
            child: Row(
              children: [
                Icon(method.icon, color: const Color(0xFF6F4E37), size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        method.name,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF3E2723),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        method.subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9E8B7A),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected
                      ? const Color(0xFF6F4E37)
                      : const Color(0xFFD8C7B6),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// (EN) Cash input plus quick-amount chips and the change preview.
  /// (KH) ប្រអប់បញ្ចូលសាច់ប្រាក់ ជាមួយប៊ូតុងលឿន និងការបង្ហាញលុយអាប់។
  Widget _buildCashSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Cash received',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF3E2723),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _cashController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            prefixText: '៛ ',
            prefixStyle: const TextStyle(
              color: Color(0xFF6F4E37),
              fontWeight: FontWeight.w700,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            _quickAmount('Exact', _db.cartTotal),
            _quickAmount('10,000', 10000),
            _quickAmount('20,000', 20000),
            _quickAmount('50,000', 50000),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: _change < 0 ? const Color(0xFFFBEAEA) : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _change < 0 ? 'Still needed' : 'Change to give',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF9E8B7A),
                ),
              ),
              Text(
                formatRiel(_change.abs()),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _change < 0
                      ? const Color(0xFFD9534F)
                      : const Color(0xFF4C8577),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _quickAmount(String label, double amount) {
    return OutlinedButton(
      onPressed: () {
        _cashController.text = amount.round().toString();
      },
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF6F4E37),
        side: const BorderSide(color: Color(0xFFE0D2C3)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      child: Text(label),
    );
  }

  Widget _buildConfirmButton() {
    return SizedBox(
      height: 54,
      child: ElevatedButton.icon(
        onPressed: _isProcessing ? null : _confirmPayment,
        icon: _isProcessing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.check_circle_outline_rounded),
        label: Text(
          _isProcessing ? 'Processing...' : 'Confirm Payment',
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6F4E37),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
