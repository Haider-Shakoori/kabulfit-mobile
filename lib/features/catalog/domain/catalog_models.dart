class CatalogCategory {
  const CatalogCategory({
    required this.slug,
    required this.name,
    this.description,
  });
  factory CatalogCategory.fromJson(Map<String, dynamic> json) =>
      CatalogCategory(
        slug: json['slug'] as String? ?? '',
        name: json['name'] as String? ?? '',
        description: json['description'] as String?,
      );
  final String slug;
  final String name;
  final String? description;
}

class CatalogProduct {
  const CatalogProduct({
    required this.slug,
    required this.sku,
    required this.name,
    required this.priceMinor,
    required this.currency,
    required this.stockAvailable,
    required this.inStock,
    this.shortDescription,
    this.category,
    this.primaryMedia,
    this.featured = false,
    this.tailoringEnabled = false,
    this.description,
    this.sizeOptions = const [],
    this.variants = const [],
  });
  factory CatalogProduct.fromJson(Map<String, dynamic> json) {
    final price = _map(json['price']);
    final stock = _map(json['stock']);
    final category = json['category'];
    return CatalogProduct(
      slug: json['slug'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      name: json['name'] as String? ?? '',
      shortDescription: json['short_description'] as String?,
      description: json['description'] as String?,
      category: category is Map
          ? CatalogCategory.fromJson(Map<String, dynamic>.from(category))
          : null,
      priceMinor: (price['minor'] as num?)?.toInt() ?? 0,
      currency: price['currency'] as String? ?? '',
      stockAvailable: (stock['available'] as num?)?.toInt() ?? 0,
      inStock: stock['in_stock'] == true,
      featured: json['featured'] == true,
      tailoringEnabled: json['tailoring_enabled'] == true,
      primaryMedia: json['primary_media'] is Map
          ? CatalogMedia.fromJson(
              Map<String, dynamic>.from(json['primary_media'] as Map),
            )
          : null,
      variants: (json['variants'] as List? ?? const [])
          .whereType<Map>()
          .map((v) => CatalogVariant.fromJson(Map<String, dynamic>.from(v)))
          .toList(),
      sizeOptions: (json['size_options'] as List? ?? const [])
          .map((value) => value.toString())
          .toList(),
    );
  }
  final String slug;
  final String sku;
  final String name;
  final String? shortDescription;
  final String? description;
  final CatalogCategory? category;
  final int priceMinor;
  final String currency;
  final int stockAvailable;
  final bool inStock;
  final bool featured;
  final bool tailoringEnabled;
  final CatalogMedia? primaryMedia;
  final List<String> sizeOptions;
  final List<CatalogVariant> variants;
}

class CatalogVariant {
  const CatalogVariant({
    required this.sku,
    required this.label,
    required this.inStock,
  });
  factory CatalogVariant.fromJson(Map<String, dynamic> json) {
    final color = _map(json['color']);
    final sku = json['sku']?.toString() ?? '';
    final label = [json['size'], color['name']]
        .where((value) => value != null && value.toString().isNotEmpty)
        .join(' / ');
    return CatalogVariant(
      sku: sku,
      label: label.isEmpty ? sku : label,
      inStock: _map(json['stock'])['in_stock'] == true,
    );
  }
  final String sku;
  final String label;
  final bool inStock;
}

class CatalogMedia {
  const CatalogMedia({
    required this.url,
    this.alt,
    this.width,
    this.height,
    this.webpSources = '',
  });
  factory CatalogMedia.fromJson(Map<String, dynamic> json) => CatalogMedia(
    url: json['url'] as String? ?? '',
    alt: json['alt'] as String?,
    width: (json['width'] as num?)?.toInt(),
    height: (json['height'] as num?)?.toInt(),
    webpSources: _map(json['sources'])['webp'] as String? ?? '',
  );
  final String url;
  final String? alt;
  final int? width;
  final int? height;
  final String webpSources;

  /// Use the smallest available WebP derivative that meets the decode width.
  /// Ignore malformed entries; the original remains the fallback.
  String urlForWidth(int pixels) {
    final candidates = <(int, String)>[];
    for (final source in webpSources.split(',')) {
      final match = RegExp(r'^\s*(\S+)\s+(\d+)w\s*$').firstMatch(source);
      if (match == null) continue;
      final candidate = match.group(1)!;
      final size = int.tryParse(match.group(2)!);
      final uri = Uri.tryParse(candidate);
      if (size == null ||
          size <= 0 ||
          uri == null ||
          uri.scheme != 'https' ||
          !uri.hasAuthority ||
          uri.userInfo.isNotEmpty) {
        continue;
      }
      candidates.add((size, candidate));
    }
    if (candidates.isEmpty) return url;
    candidates.sort((a, b) => a.$1.compareTo(b.$1));
    return candidates
        .firstWhere((item) => item.$1 >= pixels, orElse: () => candidates.last)
        .$2;
  }
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const <String, dynamic>{};
