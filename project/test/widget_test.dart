// Basic smoke test for the Khmer Eats app.
// (KH) ការសាកល្បងសាមញ្ញសម្រាប់កម្មវិធី Khmer Eats។

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:project/main.dart';
import 'package:project/models/product.dart';
import 'package:project/screens/dashboard_page.dart';
import 'package:project/screens/reports_page.dart';
import 'package:project/services/admin_data_service.dart';
import 'package:project/services/api_client.dart';
import 'package:project/services/auth_service.dart';
import 'package:project/services/database_service.dart';
import 'package:project/services/storage_service.dart';
import 'package:project/utils/currency.dart';

void main() {
  setUp(() {
    // Give the app a fresh, empty on-device database for every test.
    SharedPreferences.setMockInitialValues({});
    // Tests run without a PHP/MySQL backend, so they use the local fallback.
    ApiClient.instance.enabled = false;
  });

  testWidgets('Login screen is shown on start', (WidgetTester tester) async {
    await tester.pumpWidget(const KhmerEatsApp());
    await tester.pump();

    // The login form should be visible straight away.
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Khmer Eats'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/khmer_food_hero.jpg',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Report totals use completed orders and the date filter works', (
    WidgetTester tester,
  ) async {
    final db = DatabaseService.instance;
    db.clearCart();
    db.addToCart(db.getProductById(1)!);
    final order = db.checkout(paymentMethod: 'Cash');

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ReportsPage())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sales report'), findsOneWidget);
    expect(find.textContaining(formatRiel(order.total)), findsWidgets);
    expect(find.text('1 order · 1 item · Last 7 days'), findsOneWidget);

    await tester.tap(find.text('Last 7 days'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Today').last);
    await tester.pumpAndSettle();

    expect(find.text('1 order · 1 item · Today'), findsOneWidget);
  });

  test('Accounts and orders are saved to the database and reload', () async {
    // Start from the empty database created in setUp (also clears memory).
    await DatabaseService.instance.load();
    await AuthService.instance.load();

    // First run: the admin is seeded and then stored on the device.
    final seeded = await StorageService.instance.readRows(
      StorageService.usersKey,
    );
    expect(
      seeded.any((row) => row['email'] == AuthService.defaultAdminEmail),
      isTrue,
    );

    // A new cashier registers.
    final error = await AuthService.instance.register(
      name: 'Dara Sok',
      email: 'dara@khmereats.com',
      password: 'secret1',
    );
    expect(error, isNull);

    // A completed order is saved too.
    DatabaseService.instance.clearCart();
    DatabaseService.instance.addToCart(
      DatabaseService.instance.getProductById(1)!,
    );
    final dara = AuthService.instance.currentUser!;
    DatabaseService.instance.checkout(
      paymentMethod: 'Cash',
      cashier: dara.name,
      userEmail: dara.email,
      customerName: 'Dara Customer',
      customerPhone: '012345678',
    );
    // Let the background writes finish.
    await Future<void>.delayed(Duration.zero);

    // Reload from storage — this is what happens when the app restarts.
    await AuthService.instance.load();
    await DatabaseService.instance.load();

    // The account is still there, so this user can sign in again.
    expect(
      await AuthService.instance.signIn(
        email: 'dara@khmereats.com',
        password: 'secret1',
      ),
      isNull,
    );
    // The order and its amount survived the restart.
    expect(DatabaseService.instance.getOrders(), hasLength(1));
    expect(DatabaseService.instance.getOrders().first.cashier, 'Dara Sok');
    expect(
      DatabaseService.instance.getOrders().first.customerName,
      'Dara Customer',
    );
    expect(
      DatabaseService.instance.getOrders().first.customerPhone,
      '012345678',
    );
    expect(DatabaseService.instance.totalRevenue, greaterThan(0));
  });

  test('Every account only sees its own orders and report', () async {
    final db = DatabaseService.instance;
    final auth = AuthService.instance;

    // Start from the empty database created in setUp.
    await db.load();
    await auth.load();

    // The admin buys a dish.
    expect(
      await auth.signIn(
        email: AuthService.defaultAdminEmail,
        password: AuthService.defaultAdminPassword,
      ),
      isNull,
    );
    final admin = auth.currentUser!;
    db.clearCart();
    db.addToCart(db.getProductById(2)!);
    db.checkout(
      paymentMethod: 'Cash',
      cashier: admin.name,
      userEmail: admin.email,
    );
    expect(db.getOrders(), hasLength(1));
    expect(db.totalRevenue, greaterThan(0));

    // A brand new account starts with an empty history and report.
    expect(
      await auth.register(
        name: 'New Staff',
        email: 'new@khmereats.com',
        password: 'secret1',
      ),
      isNull,
    );
    expect(db.getOrders(), isEmpty);
    expect(db.totalRevenue, 0);

    // After the new account sells something it sees only its own sale.
    db.clearCart();
    db.addToCart(db.getProductById(2)!);
    db.checkout(
      paymentMethod: 'Cash',
      cashier: 'New Staff',
      userEmail: 'new@khmereats.com',
    );
    expect(db.getOrders(), hasLength(1));
    expect(db.getOrders().single.userEmail, 'new@khmereats.com');

    // Admin sees the store-wide order list and totals.
    await auth.signIn(
      email: AuthService.defaultAdminEmail,
      password: AuthService.defaultAdminPassword,
    );
    expect(db.getOrders(), hasLength(2));
    expect(db.totalRevenue, greaterThan(0));
    expect(
      db.getOrders().map((order) => order.userEmail).toSet(),
      containsAll([AuthService.defaultAdminEmail, 'new@khmereats.com']),
    );
  });

  testWidgets('Only admins see the admin dashboard and sales report tab', (
    WidgetTester tester,
  ) async {
    final db = DatabaseService.instance;
    final auth = AuthService.instance;
    await db.load();
    await auth.load();
    await auth.signIn(
      email: AuthService.defaultAdminEmail,
      password: AuthService.defaultAdminPassword,
    );

    await tester.pumpWidget(const MaterialApp(home: DashboardPage()));
    await tester.pumpAndSettle();
    expect(find.text('Khmer Eats Admin'), findsOneWidget);
    expect(find.text('Sales Overview'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Product Management'), findsOneWidget);

    await auth.register(
      name: 'Cashier Test',
      email: 'cashier-test@khmereats.com',
      password: 'secret1',
    );
    await tester.pumpWidget(const MaterialApp(home: DashboardPage()));
    await tester.pumpAndSettle();
    expect(find.text('Khmer Eats Admin'), findsNothing);
    expect(find.text('Reports'), findsNothing);
    expect(find.text('Categories'), findsOneWidget);
  });

  test('Admin catalog, stock and expenses persist locally', () async {
    final db = DatabaseService.instance;
    final adminData = AdminDataService.instance;
    await db.load();
    while (db.getProducts().isNotEmpty) {
      await db.deleteProduct(db.getProducts().first.id);
    }
    await db.load();
    expect(db.getProducts(), isEmpty);

    await adminData.load();
    await adminData.saveStockItem(
      const StockItem(
        id: 'rice',
        name: 'Rice',
        quantity: 12,
        unit: 'kg',
        lowStockAt: 3,
      ),
    );
    await adminData.addExpense('Rent', 50000);

    await adminData.load();
    expect(adminData.stock.single.name, 'Rice');
    expect(adminData.expenses.single.title, 'Rent');
    expect(adminData.totalExpenses, 50000);

    await db.saveProduct(
      const Product(
        id: 20,
        name: 'Test Dish',
        description: 'Admin-created dish',
        price: 12000,
        category: 'Main Dishes',
      ),
    );
    await db.load();
    expect(db.getProducts().single.name, 'Test Dish');
  });
}
