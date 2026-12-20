import 'package:flutter/material.dart';

/// BottomNavbar — the main navigation bar of the Khmer Eats shell.
/// (KH) BottomNavbar គឺជារបារនាំផ្លូវចម្បងរបស់កម្មវិធី Khmer Eats។
class BottomNavbar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// (EN) Number of items currently in the cart — shown as a badge.
  /// (KH) ចំនួនទំនិញក្នុងកន្ត្រក បង្ហាញជា badge។
  final int cartCount;
  final bool isAdmin;

  const BottomNavbar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.cartCount = 0,
    this.isAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0x0F000000),
            blurRadius: 15,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onTap,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedItemColor: const Color(0xFF6F4E37),
          unselectedItemColor: const Color(0xFFB5A79A),
          selectedLabelStyle: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 11.5),
          items: [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(
                isAdmin ? Icons.dashboard_rounded : Icons.home_rounded,
              ),
              label: isAdmin ? 'Dashboard' : 'Home',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.restaurant_outlined),
              activeIcon: Icon(Icons.restaurant_rounded),
              label: 'Menu',
            ),
            BottomNavigationBarItem(
              icon: _CartIcon(count: cartCount, filled: false),
              activeIcon: _CartIcon(count: cartCount, filled: true),
              label: 'Cart',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long_rounded),
              label: 'History',
            ),
            if (isAdmin)
              const BottomNavigationBarItem(
                icon: Icon(Icons.bar_chart_outlined),
                activeIcon: Icon(Icons.bar_chart_rounded),
                label: 'Reports',
              ),
          ],
        ),
      ),
    );
  }
}

/// Small helper that draws the cart icon together with its item-count badge.
/// (KH) ជំនួយការតូចសម្រាប់គូររូបកន្ត្រក និង badge ចំនួនទំនិញ។
class _CartIcon extends StatelessWidget {
  final int count;
  final bool filled;

  const _CartIcon({required this.count, required this.filled});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(filled ? Icons.shopping_bag_rounded : Icons.shopping_bag_outlined),
        if (count > 0)
          Positioned(
            right: -8,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              constraints: const BoxConstraints(minWidth: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFD9534F),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$count',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
