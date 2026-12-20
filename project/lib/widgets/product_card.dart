import 'package:flutter/material.dart';

import '../models/product.dart';
import '../utils/currency.dart';

/// ProductImage — renders a product photo with graceful loading + error states.
/// (EN) It first tries the local file in `assets/images/` (named after the
///      dish). If that file is missing it falls back to the network image,
///      and finally shows a brown placeholder.
/// (KH) វាព្យាយាមផ្ទុករូបពី `assets/images/` ជាមុន (ដាក់ឈ្មោះតាមម្ហូប)។
///      បើគ្មានឯកសារ វាប្រើរូបពីអ៊ីនធឺណិត ហើយចុងក្រោយបង្ហាញរូបជំនួស។
class ProductImage extends StatelessWidget {
  /// (EN) Local asset path, e.g. `assets/images/espresso.png` (may be empty).
  /// (KH) ផ្លូវរូបក្នុង assets ឧ. `assets/images/espresso.png` (អាចទទេ)។
  final String assetName;

  /// (EN) Network image used when the local asset is not available.
  /// (KH) រូបពីអ៊ីនធឺណិត ប្រើនៅពេលគ្មានរូបក្នុង assets។
  final String imageUrl;

  final BoxFit fit;

  const ProductImage({
    super.key,
    this.assetName = '',
    this.imageUrl = '',
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    if (assetName.isNotEmpty) {
      return Image.asset(
        assetName,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => _buildNetwork(),
      );
    }
    return _buildNetwork();
  }

  /// (EN) Network photo with its own loading spinner and placeholder.
  /// (KH) រូបពីអ៊ីនធឺណិត ដែលមាន spinner និងរូបជំនួសរៀងៗខ្លួន។
  Widget _buildNetwork() {
    if (imageUrl.isEmpty) return _placeholder();

    return Image.network(
      imageUrl,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _placeholder(showSpinner: true);
      },
      errorBuilder: (context, error, stackTrace) => _placeholder(),
    );
  }

  Widget _placeholder({bool showSpinner = false}) {
    return Container(
      color: const Color(0xFFF1E3D3),
      alignment: Alignment.center,
      child: showSpinner
          ? const CircularProgressIndicator(strokeWidth: 2)
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.broken_image, size: 30, color: Colors.brown),
                const SizedBox(height: 4),
                Text(
                  imageUrl.length > 20 ? 'URL too long' : imageUrl,
                  style: const TextStyle(fontSize: 8),
                ),
              ],
            ),
    );
  }
}

/// ProductCard — a single menu item shown in the grid on the Menu screen.
/// (KH) ProductCard គឺជាទំនិញមួយដែលបង្ហាញក្នុង grid នៅលើទំព័រមឺនុយ។
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onAdd;
  final VoidCallback? onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.onAdd,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0x0A000000),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- image + badge ---
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ProductImage(
                        assetName: product.assetName,
                        imageUrl: product.imageUrl,
                      ),
                      // Mock badge for UI matching
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: product.id % 2 == 0
                                ? const Color(0xE6E57373)
                                : const Color(0xE664B5F6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            product.id % 2 == 0 ? '9% OFF' : 'TOP SALE',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // --- name ---
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF3E2723),
                ),
              ),
              const SizedBox(height: 4),
              // --- price + add button ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${formatRiel(product.price)} ',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF3E2723),
                          ),
                        ),
                        if (product.id % 2 == 0)
                          TextSpan(
                            text: formatRiel(product.price * 1.1),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFFBDBDBD),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Material(
                    color: const Color(0xFFC58B3F),
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: onAdd,
                      customBorder: const CircleBorder(),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
