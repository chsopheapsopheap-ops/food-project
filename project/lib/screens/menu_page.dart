import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/database_service.dart';
import '../utils/currency.dart';
import '../widgets/product_card.dart';

/// MenuPage — browse the menu, search and add dishes to the cart.
/// (KH) ទំព័រមឺនុយ៖ រកមើល ស្វែងរក និងបន្ថែមម្ហូបទៅកន្ត្រក។
class MenuPage extends StatefulWidget {
  /// (EN) Notifies the shell that the cart changed (to refresh the badge).
  /// (KH) ជូនដំណឹងទៅ shell ថាកន្ត្រកបានផ្លាស់ប្តូរ (ដើម្បីធ្វើបច្ចុប្បន្នភាព badge)។
  final VoidCallback onCartChanged;

  const MenuPage({super.key, required this.onCartChanged});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  final DatabaseService _db = DatabaseService.instance;

  /// Empty text field inside the search bar.
  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'All';
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// (EN) Products filtered by both the selected chip and the search text.
  /// (KH) ទំនិញដែលត្រូវបានចម្រាញ់តាមប្រភេទ និងពាក្យស្វែងរក។
  List<Product> get _visibleProducts {
    final byCategory = _db.getProductsByCategory(_selectedCategory);
    if (_query.isEmpty) return byCategory;
    final lower = _query.toLowerCase();
    return byCategory
        .where(
          (p) =>
              p.name.toLowerCase().contains(lower) ||
              p.description.toLowerCase().contains(lower),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final products = _visibleProducts;

    return SafeArea(
      child: Column(
        children: [
          _buildTopHeader(),
          _buildSearchBar(),
          _buildCategoryChips(),
          Expanded(
            child: products.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return _buildProductListItem(product);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          const Text(
            'KHMER EATS',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF3E2723),
              letterSpacing: 0.5,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1E5D8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              size: 20,
              color: Color(0xFF6F4E37),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1E5D8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'EN',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFF6F4E37),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductListItem(Product product) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0x08000000),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _showProductSheet(product),
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 90,
                  height: 90,
                  child: ProductImage(
                    assetName: product.assetName,
                    imageUrl: product.imageUrl,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF3E2723),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatRiel(product.price),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF3E2723),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFE0D2C3)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _query = value),
        decoration: InputDecoration(
          hintText: 'Search',
          hintStyle: const TextStyle(color: Color(0xFFB5A79A), fontSize: 14),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFF9E8B7A),
            size: 22,
          ),
          filled: true,
          fillColor: const Color(0xFFF9F5F1),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFF1E5D8)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFF1E5D8)),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    final categories = _db.getCategories();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: categories.length,
          separatorBuilder: (context, index) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final category = categories[index];
            final selected = category == _selectedCategory;
            return GestureDetector(
              onTap: () => setState(() => _selectedCategory = category),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF6F4E37)
                      : const Color(0xFFF1E5D8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  category,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : const Color(0xFF6F4E37),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 56, color: Color(0xFFD8C7B6)),
          SizedBox(height: 12),
          Text(
            'No items match your search',
            style: TextStyle(color: Color(0xFF9E8B7A), fontSize: 14),
          ),
        ],
      ),
    );
  }

  void _showProductSheet(Product product) {
    int quantity = 1;
    String selectedPortion = 'Regular';
    String selectedSpice = 'Mild';
    String selectedAddon = 'None';
    final db = DatabaseService.instance;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.9,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0D2C3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Header with back and heart
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Color(0xFF3E2723),
                          ),
                        ),
                        const Text(
                          'Details',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF3E2723),
                          ),
                        ),
                        IconButton(
                          onPressed: () {},
                          icon: const Icon(Icons.favorite, color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Large centered photo
                          Center(
                            child: Container(
                              width: 220,
                              height: 220,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0x1A000000),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: ProductImage(
                                  assetName: product.assetName,
                                  imageUrl: product.imageUrl,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          // Name and Rating
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  product.name,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF3E2723),
                                  ),
                                ),
                              ),
                              _buildQuantityStepper(
                                quantity: quantity,
                                onDecrease: quantity > 1
                                    ? () => setSheetState(() => quantity--)
                                    : null,
                                onIncrease: () =>
                                    setSheetState(() => quantity++),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.orange,
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                '4.9/5',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF3E2723),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // Portion selection
                          _buildOptionLabel('Portion'),
                          const SizedBox(height: 12),
                          Row(
                            children: ['Regular', 'Large', 'Family'].map((s) {
                              return _buildOptionChip(
                                label: s,
                                isSelected: selectedPortion == s,
                                onTap: () =>
                                    setSheetState(() => selectedPortion = s),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 20),
                          // Spice selection
                          _buildOptionLabel('Spice level'),
                          const SizedBox(height: 12),
                          Row(
                            children: ['Mild', 'Medium', 'Hot'].map((s) {
                              return _buildOptionChip(
                                label: s,
                                isSelected: selectedSpice == s,
                                onTap: () =>
                                    setSheetState(() => selectedSpice = s),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 20),
                          // Add-on selection
                          _buildOptionLabel('Add-ons'),
                          const SizedBox(height: 12),
                          Row(
                            children: ['None', 'Fried Egg', 'Extra Meat'].map((
                              s,
                            ) {
                              return _buildOptionChip(
                                label: s,
                                isSelected: selectedAddon == s,
                                onTap: () =>
                                    setSheetState(() => selectedAddon = s),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                  // Bottom Bar with Price and Button
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0x0D000000),
                          blurRadius: 10,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Text(
                          formatRiel(product.price * quantity),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF3E2723),
                          ),
                        ),
                        const SizedBox(width: 32),
                        Expanded(
                          child: SizedBox(
                            height: 54,
                            child: ElevatedButton(
                              onPressed: () {
                                db.addToCart(product, quantity: quantity);
                                widget.onCartChanged();
                                Navigator.of(sheetContext).pop();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFC58B3F),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: const Text(
                                'Add to Cart',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildOptionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: Color(0xFF3E2723),
      ),
    );
  }

  Widget _buildOptionChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFF3E0) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFFFCC80)
                : const Color(0xFFEEEEEE),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected
                ? const Color(0xFFC58B3F)
                : const Color(0xFF9E8B7A),
          ),
        ),
      ),
    );
  }

  Widget _buildQuantityStepper({
    required int quantity,
    required VoidCallback? onDecrease,
    required VoidCallback? onIncrease,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          _stepperButton(Icons.remove_rounded, onDecrease),
          Text(
            '$quantity',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF3E2723),
            ),
          ),
          _stepperButton(Icons.add_rounded, onIncrease, isIncrease: true),
        ],
      ),
    );
  }

  Widget _stepperButton(
    IconData icon,
    VoidCallback? onTap, {
    bool isIncrease = false,
  }) {
    return IconButton(
      onPressed: onTap,
      iconSize: 18,
      icon: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isIncrease ? const Color(0xFFC58B3F) : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isIncrease ? Colors.white : const Color(0xFF3E2723),
        ),
      ),
    );
  }
}
