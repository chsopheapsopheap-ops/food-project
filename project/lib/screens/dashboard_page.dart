import 'package:flutter/material.dart';

import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../widgets/bottom_navbar.dart';
import '../widgets/product_card.dart';
import 'admin_dashboard_page.dart';
import 'admin_tools_page.dart';
import 'cart_page.dart';
import 'history_page.dart';
import 'login_page.dart';
import 'menu_page.dart';
import 'reports_page.dart';

/// DashboardPage — the main shell shown after login.
/// (EN) Holds the bottom navigation bar and swaps between the five tabs:
///      Home, Menu, Cart, History and Reports. It reads the signed-in account
///      from AuthService and owns the logout action.
/// (KH) ជាផ្ទាំងចម្បងបន្ទាប់ពី login ដែលផ្ទុក bottom navigation និងប្តូររវាង 5 tabs។
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DatabaseService _db = DatabaseService.instance;
  final AuthService _auth = AuthService.instance;

  /// 0 = Home, 1 = Menu, 2 = Cart, 3 = History, 4 = Reports
  int _index = 0;

  /// (EN) Called whenever the cart changes from any tab.
  /// (KH) ហៅនៅពេលកន្ត្រកផ្លាស់ប្តូរ ពី tab ណាមួយ។
  void _refresh() {
    if (mounted) setState(() {});
  }

  void _goToTab(int index) {
    setState(() => _index = index);
  }

  Future<void> _openAdminTool(AdminTool tool) async {
    if (_auth.currentUser?.role.toLowerCase() != 'admin') return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => AdminToolsPage(tool: tool)));
    _refresh();
  }

  /// (EN) Logout flow: ask for confirmation, close the session, empty the cart,
  ///      then clear the whole navigation stack and land back on the login screen.
  /// (KH) ដំណើរការ logout៖ សួរបញ្ជាក់ បិទ session សម្អាតកន្ត្រក រួចលុប navigation
  ///      stack ទាំងអស់ ហើយត្រលប់ទៅទំព័រចូលប្រើវិញ។
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'The current cart will be cleared and you will return to the sign-in screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Log out',
              style: TextStyle(color: Color(0xFFD9534F)),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    _auth.signOut();
    _db.clearCart();

    // pushAndRemoveUntil clears the stack so the back button cannot return here.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // The signed-in account (falls back to a guest label if the session is gone).
    final user = _auth.currentUser;
    final isAdmin = user?.role.toLowerCase() == 'admin';

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      body: IndexedStack(
        index: _index,
        children: [
          if (isAdmin)
            AdminDashboardPage(
              user: user,
              onOpenOrders: () => _goToTab(3),
              onOpenReports: () => _goToTab(4),
              onLogout: _logout,
              onOpenTool: _openAdminTool,
            )
          else
            _DashboardHome(
              user: user,
              onNewOrder: () => _goToTab(1),
              onOpenCart: () => _goToTab(2),
              onLogout: _logout,
            ),
          MenuPage(onCartChanged: _refresh),
          CartPage(
            onCartChanged: _refresh,
            // After a successful payment jump straight to the history tab.
            onOrderPlaced: () => _goToTab(3),
          ),
          // NOTE: intentionally not `const` — these tabs re-read DatabaseService
          // on every parent rebuild, so the history/report lists stay current.
          HistoryPage(),
          ReportsPage(),
        ],
      ),
      bottomNavigationBar: BottomNavbar(
        currentIndex: _index,
        onTap: _goToTab,
        cartCount: _db.cartItemCount,
        isAdmin: isAdmin,
      ),
    );
  }
}

/// _DashboardHome — the Home tab: greeting, today's numbers and quick reorder.
/// (KH) tab Home៖ សួស្តី ស្ថិតិថ្ងៃនេះ និងទំនិញពេញនិយម។
class _DashboardHome extends StatefulWidget {
  final User? user;
  final VoidCallback onNewOrder;
  final VoidCallback onOpenCart;
  final VoidCallback onLogout;

  const _DashboardHome({
    required this.user,
    required this.onNewOrder,
    required this.onOpenCart,
    required this.onLogout,
  });

  @override
  State<_DashboardHome> createState() => _DashboardHomeState();
}

class _DashboardHomeState extends State<_DashboardHome> {
  String _selectedCategory = 'All';

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService.instance;
    final products = db.getProductsByCategory(_selectedCategory);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          _buildHeader(context),
          const SizedBox(height: 26),
          _buildPromoBanner(),
          const SizedBox(height: 28),
          _buildCategoriesSection(db),
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 18,
              crossAxisSpacing: 18,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) {
              final product = products[index];
              return ProductCard(
                product: product,
                onAdd: () {
                  db.addToCart(product);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${product.name} added to cart'),
                      duration: const Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: const Color(0xFF6F4E37),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => _showAccountSheet(context),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(color: const Color(0x0D000000), blurRadius: 8),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Container(
                color: const Color(0xFF6F4E37),
                alignment: Alignment.center,
                child: Text(
                  widget.user?.initials ?? '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.user?.name ?? 'Jhon Anderson',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF3E2723),
                ),
              ),
              const Text(
                'Good Morning 👋',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF9E8B7A),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: const Color(0x0D000000), blurRadius: 8),
            ],
          ),
          child: const Icon(Icons.search, color: Color(0xFF3E2723), size: 22),
        ),
      ],
    );
  }

  Widget _buildPromoBanner() {
    return Container(
      height: 176,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFE0B2), Color(0xFFFFCC80)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final imageWidth = (constraints.maxWidth * 0.34).clamp(100.0, 185.0);
          return Stack(
            children: [
              Positioned(
                right: 14,
                top: 12,
                bottom: 12,
                width: imageWidth,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/images/khmer_food_hero.jpg',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: const Color(0xFFFFE9CA),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.restaurant_rounded,
                        size: 42,
                        color: Color(0x339E8B7A),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(22, 16, imageWidth + 28, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Today Only',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF8D6E63),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '70% OFF',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF3E2723),
                      ),
                    ),
                    const Text(
                      'Super Discount',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF5D4037),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: widget.onNewOrder,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC58B3F),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        'Order Now',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCategoriesSection(DatabaseService db) {
    final categories = db.getCategories();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Categories',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF3E2723),
              ),
            ),
            TextButton(
              onPressed: widget.onNewOrder,
              child: const Text(
                'See all',
                style: TextStyle(
                  color: Color(0xFF9E8B7A),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final cat = categories[index];
              final isSelected = _selectedCategory == cat;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = cat),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFC58B3F) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFFC58B3F)
                          : const Color(0xFFEEEEEE),
                    ),
                  ),
                  child: Text(
                    cat,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF9E8B7A),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAccountSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFFF8F0),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0D2C3),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: const Color(0xFF6F4E37),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.user?.name ?? 'Guest',
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF3E2723),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              widget.user?.email ?? 'Not signed in',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF9E8B7A)),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF1E5D8),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${widget.user?.role ?? 'Cashier'} · Khmer Eats',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6F4E37),
                ),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  widget.onLogout();
                },
                icon: const Icon(Icons.logout_rounded, size: 19),
                label: const Text(
                  'Log out',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFD9534F),
                  side: const BorderSide(color: Color(0xFFF0C8C8)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
