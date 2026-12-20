/// Product model — a single food/drink item sold by Khmer Eats.
/// (KH) Product គឺជាម៉ូដែលតំណាងឱ្យអាហារ ឬភេសជ្ជៈដែល Khmer Eats លក់។
class Product {
  final int id;
  final String name;
  final String description;
  final double price;
  final String category;

  /// (EN) Path of the local image stored in `assets/images/` (e.g.
  ///      `assets/images/espresso.png`). The app loads this file from the
  ///      assets bundle first and only falls back to `imageUrl` when the
  ///      local file is missing.
  /// (KH) ផ្លូវរូបភាពក្នុង `assets/images/` (ឧ. `assets/images/espresso.png`)។
  ///      App ផ្ទុករូបនេះពី assets មុន ហើយប្រើ `imageUrl` ជំនួស នៅពេលគ្មានឯកសារ។
  final String assetName;

  /// (EN) Remote image used as a fallback when the local asset is unavailable.
  /// (KH) រូបភាពពីអ៊ីនធឺណិត ប្រើជំនួស នៅពេលគ្មានរូបក្នុង assets។
  final String imageUrl;

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    this.assetName = '',
    this.imageUrl = '',
  });

  /// (EN) Convert a product into a map (useful when saving to a real DB).
  /// (KH) បំលែង product ទៅជា map សម្រាប់រក្សាទុកក្នុង database។
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'category': category,
      'assetName': assetName,
      'imageUrl': imageUrl,
    };
  }

  /// (EN) Rebuild a product from a map.
  /// (KH) បង្កើត product ឡើងវិញពី map។
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int,
      name: map['name'] as String,
      description: map['description'] as String,
      price: (map['price'] as num).toDouble(),
      category: map['category'] as String,
      assetName: map['assetName'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
    );
  }
}
