import 'package:dio/dio.dart';

class ProductInfo {
  final String name;
  final String category;

  const ProductInfo({required this.name, required this.category});
}

class ProductLookupRepository {
  final _dio = Dio(BaseOptions(
    baseUrl: 'https://world.openfoodfacts.org/api/v0',
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 8),
  ));

  Future<ProductInfo?> lookup(String barcode) async {
    try {
      final response = await _dio.get('/product/$barcode.json');
      final data = response.data as Map<String, dynamic>;

      if (data['status'] != 1) return null;

      final product = data['product'] as Map<String, dynamic>;

      final name = (product['product_name'] as String? ?? '').trim();
      if (name.isEmpty) return null;

      final categoryTags =
          (product['categories_tags'] as List<dynamic>? ?? [])
              .map((e) => e.toString().toLowerCase())
              .toList();

      return ProductInfo(
        name: name,
        category: _mapCategory(categoryTags),
      );
    } catch (_) {
      return null;
    }
  }

  String _mapCategory(List<String> tags) {
    for (final tag in tags) {
      if (_contains(tag, ['dairy', 'milk', 'cheese', 'yogurt', 'cream', 'butter'])) {
        return 'Млечни';
      }
      if (_contains(tag, ['meat', 'beef', 'pork', 'chicken', 'poultry', 'fish', 'seafood'])) {
        return 'Месо';
      }
      if (_contains(tag, ['vegetable', 'veggie', 'salad', 'tomato', 'pepper', 'carrot'])) {
        return 'Зеленчук';
      }
      if (_contains(tag, ['fruit', 'apple', 'banana', 'orange', 'berry', 'mango'])) {
        return 'Овошје';
      }
      if (_contains(tag, ['beverage', 'drink', 'juice', 'water', 'soda', 'coffee', 'tea', 'wine', 'beer'])) {
        return 'Пијалоци';
      }
      if (_contains(tag, ['cereal', 'pasta', 'bread', 'flour', 'rice', 'grain', 'snack', 'biscuit', 'cracker', 'chip'])) {
        return 'Суви продукти';
      }
      if (_contains(tag, ['frozen', 'ice'])) {
        return 'Замрзнати';
      }
    }
    return 'Друго';
  }

  bool _contains(String tag, List<String> keywords) =>
      keywords.any((k) => tag.contains(k));
}
