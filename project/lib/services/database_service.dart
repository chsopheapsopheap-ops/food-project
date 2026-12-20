import 'dart:async';

import '../models/order.dart';
import '../models/product.dart';
import '../models/user.dart';
import 'api_client.dart';
import 'storage_service.dart';

/// DatabaseService — the single source of truth for the whole app.
/// (EN) Seeds the menu, holds the active cart and stores finished orders. Every
///      completed order is also written to StorageService, so the sales history
///      and reports are still there after the app is closed and reopened.
/// (KH) ផ្ទុកមឺនុយ កន្ត្រក និងប្រវត្តិការបញ្ជាទិញ។ រាល់ការបញ្ជាទិញត្រូវបានសរសេរទៅ
///      StorageService ផងដែរ ដូច្នេះប្រវត្តិលក់ និងរបាយការណ៍នៅតែមានក្រោយបិទកម្មវិធី។
class DatabaseService {
  DatabaseService._internal();

  /// Global instance used across every screen.
  static final DatabaseService instance = DatabaseService._internal();

  // --- internal storage -----------------------------------------------------
  final List<Product> _products = <Product>[];
  final List<CartItem> _cart = <CartItem>[];
  final List<Order> _orders = <Order>[];
  int _orderSequence = 1000;

  /// (EN) Account currently signed in. History and reports are limited to this
  ///      user's own orders, so a new account never sees someone else's sales.
  /// (KH) គណនីដែលកំពុងចូលប្រើ។ ប្រវត្តិ និងរបាយការណ៍បង្ហាញតែការបញ្ជាទិញរបស់ខ្លួន។
  User? _activeUser;

  bool _seeded = false;

  /// (EN) Tax rate applied on top of the cart subtotal (5%).
  /// (KH) អត្រាពន្ធលើតម្លៃសរុបនៃកន្ត្រក (5%)។
  static const double taxRate = 0.05;

  // --- persistence ----------------------------------------------------------

  /// (EN) Point history and reports at the signed-in account. Called by
  ///      AuthService on every sign-in, sign-up and sign-out.
  /// (KH) កំណត់ប្រវត្តិ និងរបាយការណ៍ទៅគណនីដែលកំពុងចូលប្រើ។
  void setActiveUser(User? user) {
    _activeUser = user;
  }

  /// (EN) Orders that the signed-in account is allowed to see.
  ///      With no one signed in, every order is visible.
  /// (KH) ការបញ្ជាទិញដែលគណនីកំពុងចូលប្រើអាចមើលឃើញ។
  List<Order> _visibleOrders() {
    final user = _activeUser;
    if (user == null) return _orders;
    if (user.role.toLowerCase() == 'admin') return _orders;
    return _orders
        .where((order) => order.belongsTo(email: user.email, name: user.name))
        .toList();
  }

  /// (EN) Restore the saved order history and invoice counter from the device,
  ///      so reports and history survive an app restart.
  /// (KH) ផ្ទុកប្រវត្តិការបញ្ជាទិញ និងលេខវិក្កយបត្រពីឧបករណ៍វិញ ដើម្បីឱ្យរបាយការណ៍
  ///      និងប្រវត្តិនៅដដែលក្រោយបិទកម្មវិធី។
  Future<void> load() async {
    final storage = StorageService.instance;

    final rows = await storage.readRows(StorageService.ordersKey);
    _orders
      ..clear()
      ..addAll(rows.map(Order.fromMap));

    _seeded = false;
    _products.clear();
    final catalogInitialized =
        await storage.readInt(StorageService.productsInitializedKey) == 1;
    final savedProducts = await storage.readRows(StorageService.productsKey);
    if (catalogInitialized) {
      _seeded = true;
      _products.addAll(savedProducts.map(Product.fromMap));
    } else {
      _seed();
    }

    _orderSequence =
        await storage.readInt(StorageService.orderSequenceKey) ??
        _orderSequence;

    unawaited(_flushPendingOrders());
  }

  /// (EN) Pull one account's orders from MySQL and merge them into the local
  ///      history. Called after sign-in. Does nothing while offline.
  /// (KH) ទាញការបញ្ជាទិញរបស់គណនីមួយពី MySQL ហើយបញ្ចូលក្នុងប្រវត្តិក្នុងឧបករណ៍។
  Future<void> syncOrders({
    required String email,
    bool includeAll = false,
    String adminPassword = '',
  }) async {
    final result = await ApiClient.instance.fetchOrderRows(
      email: email,
      includeAll: includeAll,
      adminPassword: adminPassword,
    );
    if (!result.isOk) return;

    var changed = false;
    for (final row in result.value!) {
      final order = _orderFromServerRow(row);
      if (order == null) continue;
      if (_orders.any((existing) => existing.id == order.id)) continue;
      _orders.add(order);
      changed = true;
    }

    if (changed) {
      _orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      await _persistOrders();
    }
  }

  /// (EN) Rebuild an Order from an API row, resolving products from the menu.
  /// (KH) បង្កើត Order ពី row របស់ API ដោយរកមើលទំនិញពីមឺនុយ។
  Order? _orderFromServerRow(Map<String, dynamic> row) {
    final id = row['id'] as String? ?? '';
    if (id.isEmpty) return null;

    final rawItems = row['items'];
    final items = <CartItem>[];
    if (rawItems is List) {
      for (final raw in rawItems.whereType<Map>()) {
        final item = Map<String, dynamic>.from(raw);
        final product = getProductById(
          (item['productId'] as num?)?.toInt() ?? -1,
        );
        // Skip items whose product is no longer on the menu.
        if (product == null) continue;
        items.add(
          CartItem(
            product: product,
            quantity: (item['quantity'] as num?)?.toInt() ?? 1,
          ),
        );
      }
    }

    return Order(
      id: id,
      items: items,
      subtotal: (row['subtotal'] as num?)?.toDouble() ?? 0,
      tax: (row['tax'] as num?)?.toDouble() ?? 0,
      total: (row['total'] as num?)?.toDouble() ?? 0,
      paymentMethod: row['paymentMethod'] as String? ?? 'Cash',
      cashier: row['cashier'] as String? ?? 'Cashier',
      userEmail: row['userEmail'] as String? ?? '',
      customerName: row['customerName'] as String? ?? '',
      customerPhone: row['customerPhone'] as String? ?? '',
      createdAt:
          DateTime.tryParse(row['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  /// (EN) Send a finished order to MySQL; queue it if the backend is offline.
  /// (KH) បញ្ជូនការបញ្ជាទិញទៅ MySQL; បើ offline ទុកជាជួររង់ចាំ។
  Future<void> _pushOrder(Order order) async {
    if (order.userEmail.isEmpty) return;

    final result = await ApiClient.instance.pushOrder(order);
    if (result.isOffline) await _queuePendingOrder(order);
  }

  Future<void> _queuePendingOrder(Order order) async {
    final storage = StorageService.instance;
    final rows = await storage.readRows(StorageService.pendingOrdersKey);
    if (rows.any((row) => row['id'] == order.id)) return;
    rows.add(order.toMap());
    await storage.writeRows(StorageService.pendingOrdersKey, rows);
  }

  /// (EN) Deliver orders taken while offline, once MySQL is reachable again.
  /// (KH) បញ្ជូនការបញ្ជាទិញដែលបានលក់ពេល offline ពេលភ្ជាប់ MySQL បានវិញ។
  Future<void> _flushPendingOrders() async {
    final storage = StorageService.instance;
    final rows = await storage.readRows(StorageService.pendingOrdersKey);
    if (rows.isEmpty) return;
    if (!await ApiClient.instance.ping()) return;

    final remaining = <Map<String, dynamic>>[];
    for (final row in rows) {
      final result = await ApiClient.instance.pushOrder(Order.fromMap(row));
      if (result.isOffline) remaining.add(row);
    }
    await storage.writeRows(StorageService.pendingOrdersKey, remaining);
  }

  /// (EN) Write every order (and the invoice counter) back to the device.
  /// (KH) សរសេរការបញ្ជាទិញទាំងអស់ (និងលេខវិក្កយបត្រ) ត្រលប់ទៅឧបករណ៍វិញ។
  Future<void> _persistOrders() async {
    final storage = StorageService.instance;
    await storage.writeRows(
      StorageService.ordersKey,
      _orders.map((order) => order.toMap()).toList(),
    );
    await storage.writeInt(StorageService.orderSequenceKey, _orderSequence);
  }

  // --- seed data ------------------------------------------------------------

  static String _img(String prompt, String size) {
    final encoded = Uri.encodeComponent(prompt);
    return 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image'
        '?prompt=$encoded&image_size=$size';
  }

  /// (EN) Build the local asset path from a dish name, so each product uses
  ///      an image file named after itself, e.g.
  ///      "Beef Lok Lak" -> "assets/images/beef_lok_lak.jpg".
  /// (KH) បង្កើតផ្លូវរូបភាពក្នុង assets ពីឈ្មោះមុខម្ហូប ដូចជា
  ///      "Beef Lok Lak" -> "assets/images/beef_lok_lak.jpg"។
  static String assetFor(String dishName) {
    final fileName = dishName
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return 'assets/images/$fileName.jpg';
  }

  /// (EN) Load the Cambodian food menu. Called once, lazily.
  /// (KH) ផ្ទុកមឺនុយអាហារខ្មែរ ដោយហៅតែម្តង។
  void _seed() {
    if (_seeded) return;
    _seeded = true;

    const mainDishes = 'Main Dishes';
    const saladsSoup = 'Salads & Soup';
    const noodlesRice = 'Noodles & Rice';
    const drinks = 'Drinks';
    const desserts = 'Desserts';

    _products.addAll([
      Product(
        id: 1,
        name: 'ឡុកឡាក់សាច់គោ',
        description:
            'Sizzling stir-fried beef with black pepper, served with rice '
            'and a lime-pepper dip.',
        price: 25000,
        category: mainDishes,
        assetName: assetFor('Beef Lok Lak'),
        imageUrl: _img(
          'cambodian beef lok lak with rice and lime pepper sauce, '
              'professional food photography, warm light',
          'square',
        ),
      ),
      Product(
        id: 2,
        name: 'អាម៉ុកត្រី',
        description:
            'Steamed fish curry in coconut milk and kroeung, served in a '
            'banana leaf.',
        price: 22000,
        category: mainDishes,
        assetName: assetFor('Fish Amok'),
        imageUrl: _img(
          'cambodian fish amok steamed coconut curry in banana leaf, '
              'professional food photography, warm light',
          'square',
        ),
      ),
      Product(
        id: 3,
        name: 'ការីក្រហមខ្មែរ',
        description:
            'Fragrant coconut curry with chicken, potato and fresh kroeung '
            'spices.',
        price: 20000,
        category: mainDishes,
        assetName: assetFor('Khmer Red Curry'),
        imageUrl: _img(
          'cambodian khmer red curry with chicken and potato, '
              'professional food photography, warm light',
          'square',
        ),
      ),
      Product(
        id: 4,
        name: 'សាច់មាន់ស្លឹកគ្រៃ',
        description:
            'Grilled chicken marinated in lemongrass, garlic and '
            'turmeric.',
        price: 18000,
        category: mainDishes,
        assetName: assetFor('Lemongrass Chicken'),
        imageUrl: _img(
          'grilled lemongrass chicken cambodian style, '
              'professional food photography, warm light',
          'square',
        ),
      ),
      Product(
        id: 5,
        name: 'ឡាបខ្មែរ',
        description: 'Khmer beef salad with lime, herbs and roasted peanuts.',
        price: 18000,
        category: saladsSoup,
        assetName: assetFor('Lap Khmer'),
        imageUrl: _img(
          'cambodian lap khmer beef salad with herbs and lime, '
              'professional food photography, bright light',
          'square',
        ),
      ),
      Product(
        id: 6,
        name: 'គុយទាវ',
        description:
            'Clear pork broth with rice noodles, minced pork and fresh herbs.',
        price: 15000,
        category: saladsSoup,
        assetName: assetFor('Kuy Teav'),
        imageUrl: _img(
          'cambodian kuy teav pork noodle soup in a white bowl, '
              'professional food photography, top view, warm light',
          'square',
        ),
      ),
      Product(
        id: 7,
        name: 'នំបញ្ចុក',
        description:
            'Rice vermicelli with green fish curry and fresh '
            'vegetables.',
        price: 12000,
        category: noodlesRice,
        assetName: assetFor('Nom Banh Chok'),
        imageUrl: _img(
          'cambodian nom banh chok noodles with green fish curry, '
              'professional food photography, warm light',
          'square',
        ),
      ),
      Product(
        id: 8,
        name: 'បាយសាច់ជ្រូក',
        description: 'Grilled marinated pork over steamed rice with pickles.',
        price: 10000,
        category: noodlesRice,
        assetName: assetFor('Bai Sach Chrouk'),
        imageUrl: _img(
          'cambodian bai sach chrouk grilled pork with rice, '
              'professional food photography, warm light',
          'square',
        ),
      ),
      Product(
        id: 9,
        name: 'កាហ្វេទឹកកក',
        description: 'Strong coffee with sweet condensed milk over ice.',
        price: 5000,
        category: drinks,
        assetName: assetFor('Iced Khmer Coffee'),
        imageUrl: _img(
          'cambodian iced coffee with condensed milk in a tall glass, '
              'professional drink photography, bright background',
          'square',
        ),
      ),
      Product(
        id: 10,
        name: 'ទឹកដូងស្រស់',
        description: 'Chilled young coconut water served in the shell.',
        price: 6000,
        category: drinks,
        assetName: assetFor('Fresh Coconut'),
        imageUrl: _img(
          'fresh young coconut water served in the coconut, '
              'professional beverage photography, tropical mood',
          'square',
        ),
      ),
      Product(
        id: 11,
        name: 'សង់ខ្យាល្ពៅ',
        description:
            'Steamed pumpkin coconut custard, a classic Khmer '
            'dessert.',
        price: 8000,
        category: desserts,
        assetName: assetFor('Sankhya Lapov'),
        imageUrl: _img(
          'cambodian sankhya lapov pumpkin coconut custard dessert, '
              'professional dessert photography, elegant plating',
          'square',
        ),
      ),
    ]);
  }

  // --- products -------------------------------------------------------------

  /// (EN) All products on the menu.
  /// (KH) ទំនិញទាំងអស់នៅក្នុងមឺនុយ។
  List<Product> getProducts() {
    _seed();
    return List.unmodifiable(_products);
  }

  /// (EN) Distinct category names, with "All" prepended for the filter bar.
  /// (KH) ប្រភេទទំនិញខុសៗគ្នា ដោយបន្ថែម "All" នៅដើមសម្រាប់របារជ្រើសរើស។
  List<String> getCategories() {
    _seed();
    final categories = <String>{};
    for (final product in _products) {
      categories.add(product.category);
    }
    return ['All', ...categories];
  }

  /// (EN) Products filtered by category ("All" returns everything).
  /// (KH) ទំនិញតាមប្រភេទ ("All" បង្ហាញទាំងអស់)។
  List<Product> getProductsByCategory(String category) {
    _seed();
    if (category == 'All') return List.unmodifiable(_products);
    return _products.where((p) => p.category == category).toList();
  }

  Product? getProductById(int id) {
    _seed();
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }

  /// (EN) Add or update a menu product and persist the catalog.
  /// (KH) បន្ថែម ឬកែប្រែមុខម្ហូប ហើយរក្សាទុកមឺនុយ។
  Future<void> saveProduct(Product product) async {
    _seed();
    final index = _products.indexWhere((item) => item.id == product.id);
    if (index < 0) {
      _products.add(product);
    } else {
      _products[index] = product;
    }
    await StorageService.instance.writeRows(
      StorageService.productsKey,
      _products.map((item) => item.toMap()).toList(),
    );
    await StorageService.instance.writeInt(
      StorageService.productsInitializedKey,
      1,
    );
  }

  /// (EN) Allocate an unused product id for admin-created menu items.
  /// (KH) បង្កើតលេខសម្គាល់ថ្មីសម្រាប់មុខម្ហូបដែល admin បន្ថែម។
  int get nextProductId {
    _seed();
    return _products.fold(
          0,
          (highest, item) => item.id > highest ? item.id : highest,
        ) +
        1;
  }

  /// (EN) Delete a menu product without changing historical order snapshots.
  /// (KH) លុបមុខម្ហូបចេញពីមឺនុយ ដោយមិនប៉ះពាល់ប្រវត្តិការបញ្ជាទិញ។
  Future<void> deleteProduct(int id) async {
    _seed();
    _products.removeWhere((item) => item.id == id);
    await StorageService.instance.writeRows(
      StorageService.productsKey,
      _products.map((item) => item.toMap()).toList(),
    );
    await StorageService.instance.writeInt(
      StorageService.productsInitializedKey,
      1,
    );
  }

  // --- cart -----------------------------------------------------------------

  /// (EN) Current cart contents.
  /// (KH) មាតិកាកន្ត្រកបច្ចុប្បន្ន។
  List<CartItem> getCart() => List.unmodifiable(_cart);

  /// (EN) Total number of items in the cart (used for the badge).
  /// (KH) ចំនួនទំនិញសរុបក្នុងកន្ត្រក (សម្រាប់ badge)។
  int get cartItemCount => _cart.fold(0, (sum, item) => sum + item.quantity);

  bool get isCartEmpty => _cart.isEmpty;

  /// (EN) Add a product; increases quantity if it is already in the cart.
  /// (KH) បន្ថែមទំនិញ ប្រសិនបើមានរួចហើយ បង្កើនចំនួនជំនួសវិញ។
  void addToCart(Product product, {int quantity = 1}) {
    final existing = _findCartItem(product.id);
    if (existing != null) {
      existing.quantity += quantity;
    } else {
      _cart.add(CartItem(product: product, quantity: quantity));
    }
  }

  void increaseQuantity(int productId) {
    final item = _findCartItem(productId);
    if (item != null) item.quantity++;
  }

  /// (EN) Decrease quantity and remove the line when it reaches zero.
  /// (KH) បន្ថយចំនួន ហើយលុបទំនិញចេញនៅពេលចំនួនទៅដល់ 0។
  void decreaseQuantity(int productId) {
    final item = _findCartItem(productId);
    if (item == null) return;
    if (item.quantity <= 1) {
      _cart.remove(item);
    } else {
      item.quantity--;
    }
  }

  void removeFromCart(int productId) {
    _cart.removeWhere((item) => item.product.id == productId);
  }

  void clearCart() => _cart.clear();

  CartItem? _findCartItem(int productId) {
    for (final item in _cart) {
      if (item.product.id == productId) return item;
    }
    return null;
  }

  /// (EN) Sum of every line subtotal, before tax.
  /// (KH) ផលបូកតម្លៃទំនិញទាំងអស់ មុនពន្ធ។
  double get cartSubtotal =>
      _cart.fold(0.0, (sum, item) => sum + item.subtotal);

  double get cartTax => cartSubtotal * taxRate;

  double get cartTotal => cartSubtotal + cartTax;

  // --- orders ---------------------------------------------------------------

  /// (EN) Turn the current cart into a saved order and empty the cart.
  /// (KH) បំលែងកន្ត្រកបច្ចុប្បន្នទៅជា order រក្សាទុក ហើយសម្អាតកន្ត្រក។
  Order checkout({
    required String paymentMethod,
    String cashier = 'Cashier',
    String userEmail = '',
    String customerName = '',
    String customerPhone = '',
  }) {
    final subtotal = cartSubtotal;
    final tax = cartTax;

    final order = Order(
      id: 'INV-${++_orderSequence}',
      // Copy the items so later cart edits cannot mutate history.
      items: _cart
          .map(
            (item) => CartItem(product: item.product, quantity: item.quantity),
          )
          .toList(),
      subtotal: subtotal,
      tax: tax,
      total: subtotal + tax,
      paymentMethod: paymentMethod,
      cashier: cashier,
      userEmail: userEmail,
      customerName: customerName.trim(),
      customerPhone: customerPhone.trim(),
      createdAt: DateTime.now(),
    );

    _orders.insert(0, order);
    clearCart();
    // Save in the background so the receipt appears immediately.
    unawaited(_persistOrders());
    // Mirror the sale into MySQL (queued when the backend is offline).
    unawaited(_pushOrder(order));
    return order;
  }

  /// (EN) Order history for the signed-in account, newest first.
  /// (KH) ប្រវត្តិការបញ្ជាទិញរបស់គណនីកំពុងចូលប្រើ ថ្មីបំផុតនៅខាងដើម។
  List<Order> getOrders() => List.unmodifiable(_visibleOrders());

  // --- reports --------------------------------------------------------------

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  /// (EN) Revenue collected today.
  /// (KH) ចំណូលដែលប្រមូលបាននៅថ្ងៃនេះ។
  double get todayRevenue => _visibleOrders()
      .where((order) => _isToday(order.createdAt))
      .fold(0.0, (sum, order) => sum + order.total);

  int get todayOrderCount =>
      _visibleOrders().where((order) => _isToday(order.createdAt)).length;

  int get todayCupsSold => _visibleOrders()
      .where((order) => _isToday(order.createdAt))
      .fold(0, (sum, order) => sum + order.itemCount);

  double get totalRevenue =>
      _visibleOrders().fold(0.0, (sum, order) => sum + order.total);

  double get averageOrderValue {
    final orders = _visibleOrders();
    return orders.isEmpty ? 0 : totalRevenue / orders.length;
  }

  /// (EN) Returns sales amount for each hour of today (0 to 23).
  /// (KH) បញ្ជូនមកវិញនូវចំនួនលក់សម្រាប់ម៉ោងនីមួយៗនៃថ្ងៃនេះ (0 ដល់ 23)។
  List<double> getHourlySalesToday() {
    final hourly = List.filled(24, 0.0);
    for (final order in _visibleOrders()) {
      if (_isToday(order.createdAt)) {
        hourly[order.createdAt.hour] += order.total;
      }
    }
    return hourly;
  }

  /// (EN) Best selling products, most sold first.
  /// (KH) ទំនិញលក់ដាច់បំផុត តម្រៀបតាមចំនួនលក់។
  List<MapEntry<Product, int>> getBestSellers({int limit = 5}) {
    final tally = <int, int>{};
    final products = <int, Product>{};

    for (final order in _visibleOrders()) {
      for (final item in order.items) {
        tally[item.product.id] = (tally[item.product.id] ?? 0) + item.quantity;
        products[item.product.id] = item.product;
      }
    }

    final entries =
        tally.entries.map((e) => MapEntry(products[e.key]!, e.value)).toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    return entries.take(limit).toList();
  }
}
