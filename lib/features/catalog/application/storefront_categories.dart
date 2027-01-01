/// The four public storefront departments use stable Laravel category slugs.
/// Labels are local UTF-8 translations rather than unreliable imported names.
enum StorefrontCategory {
  men('Men', 'مردانه', 'نارینه', '2b37f3480_1.webp'),
  women('Women', 'زنانه', 'ښځینه', '0d9b271e2_1.webp'),
  boys('Boys', 'پسرانه', 'هلکان', '9a8998f13_5.png'),
  girls('Girls', 'دخترانه', 'نجونې', 'b31ec3a1c_1.webp');

  const StorefrontCategory(this.english, this.dari, this.pashto, this.file);
  final String english;
  final String dari;
  final String pashto;
  final String file;

  String get slug => name;
  String get asset => 'assets/storefront/$file';

  String label(String locale) => switch (locale) {
    'fa' => dari,
    'ps' => pashto,
    _ => english,
  };

  static StorefrontCategory? fromSlug(String? slug) {
    for (final category in values) {
      if (category.slug == slug?.trim().toLowerCase()) return category;
    }
    return null;
  }
}

/// For the public departments, never display corrupted database translations.
/// Other categories remain discoverable in the complete shop and search.
String storefrontCategoryLabel(String? slug, String fallback, String locale) {
  final category = StorefrontCategory.fromSlug(slug);
  if (category != null) return category.label(locale);
  if (fallback.trim().isNotEmpty && !RegExp(r'^[?\s�]+$').hasMatch(fallback)) {
    return fallback;
  }
  return (slug ?? '').replaceAll('-', ' ');
}

/// Exact hero assets from the website homepage, bundled for instant display.
const storefrontHeroAssets = [
  'assets/storefront/6b7f27f2f_H1.webp',
  'assets/storefront/f2989fdbd_H2.webp',
  'assets/storefront/b6b455e59_H3.webp',
];
