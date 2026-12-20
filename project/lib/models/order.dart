import 'product.dart';

/// CartItem — a product plus the quantity chosen by the customer.
/// (KH) CartItem គឺជា product មួយ បូកនឹងចំនួនដែលអតិថិជនបានជ្រើសរើស។
class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});

  /// (EN) Total price of this line (unit price x quantity).
  /// (KH) តម្លៃសរុបនៃទំនិញបន្ទាត់នេះ (តម្លៃរាយ x ចំនួន)។
  double get subtotal => product.price * quantity;

  /// (EN) One row of an order's line items when stored on the device.
  /// (KH) row មួយនៃទំនិញក្នុងការបញ្ជាទិញ ពេលរក្សាទុកក្នុងឧបករណ៍។
  Map<String, dynamic> toMap() {
    return {'product': product.toMap(), 'quantity': quantity};
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      product: Product.fromMap(
        Map<String, dynamic>.from(map['product'] as Map),
      ),
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}

/// Order — a completed purchase saved into the order history.
/// (KH) Order គឺជាការទិញដែលបានបញ្ចប់ ហើយរក្សាទុកក្នុងប្រវត្តិការបញ្ជាទិញ។
class Order {
  final String id;
  final List<CartItem> items;
  final double subtotal;
  final double tax;
  final double total;
  final String paymentMethod;
  final String cashier;
  final DateTime createdAt;
  final String customerName;
  final String customerPhone;

  /// (EN) Email of the account that made this sale. Every user only sees the
  ///      orders (and reports) that belong to their own account.
  /// (KH) អ៊ីមែលរបស់គណនីដែលបានលក់នេះ។ អ្នកប្រើម្នាក់ៗឃើញតែការបញ្ជាទិញរបស់ខ្លួន។
  final String userEmail;

  Order({
    required this.id,
    required this.items,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.paymentMethod,
    required this.cashier,
    required this.createdAt,
    this.userEmail = '',
    this.customerName = '',
    this.customerPhone = '',
  });

  /// (EN) True when this order belongs to the given account. Orders saved
  ///      before accounts were recorded fall back to the cashier name.
  /// (KH) ពិត បើការបញ្ជាទិញនេះជារបស់គណនីដែលបានផ្តល់។
  bool belongsTo({required String email, required String name}) {
    if (userEmail.isNotEmpty) {
      return userEmail.toLowerCase() == email.toLowerCase();
    }
    return cashier == name;
  }

  /// (EN) How many cups/items are inside this order.
  /// (KH) ចំនួនទំនិញសរុបនៅក្នុង order នេះ។
  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  /// (EN) One row of the `orders` table in local storage.
  /// (KH) ជា row មួយនៃតារាង `orders` ក្នុង storage។
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
      'paymentMethod': paymentMethod,
      'cashier': cashier,
      'userEmail': userEmail,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'createdAt': createdAt.toIso8601String(),
      'items': items.map((item) => item.toMap()).toList(),
    };
  }

  /// (EN) Rebuild a saved order from a stored row.
  /// (KH) បង្កើតការបញ្ជាទិញឡើងវិញពី row ដែលបានរក្សាទុក។
  factory Order.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    return Order(
      id: map['id'] as String? ?? '',
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) => CartItem.fromMap(Map<String, dynamic>.from(item)),
                )
                .toList()
          : <CartItem>[],
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
      tax: (map['tax'] as num?)?.toDouble() ?? 0,
      total: (map['total'] as num?)?.toDouble() ?? 0,
      paymentMethod: map['paymentMethod'] as String? ?? 'Cash',
      cashier: map['cashier'] as String? ?? 'Cashier',
      userEmail: map['userEmail'] as String? ?? '',
      customerName: map['customerName'] as String? ?? '',
      customerPhone: map['customerPhone'] as String? ?? '',
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
