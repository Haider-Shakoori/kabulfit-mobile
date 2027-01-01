import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kabulfit_mobile/core/config/providers.dart';
import 'package:kabulfit_mobile/core/network/api_client.dart';
import 'package:kabulfit_mobile/features/catalog/application/storefront_categories.dart';
import 'package:kabulfit_mobile/features/catalog/presentation/catalog_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockApi extends Mock implements ApiClient {}

Map<String, dynamic> item(String slug, String category) => {
  'sku': slug,
  'slug': slug,
  'name': slug,
  'category': {'slug': category, 'name': '????'},
  'stock': {'in_stock': true},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'only four departments, correctly translated regardless of API names',
    () {
      expect(StorefrontCategory.values.map((c) => c.slug), [
        'men',
        'women',
        'boys',
        'girls',
      ]);
      final expected = {
        'en': ['Men', 'Women', 'Boys', 'Girls'],
        'fa': ['مردانه', 'زنانه', 'پسرانه', 'دخترانه'],
        'ps': ['نارینه', 'ښځینه', 'هلکان', 'نجونې'],
      };
      for (final entry in expected.entries) {
        expect(
          StorefrontCategory.values.map(
            (c) => storefrontCategoryLabel(c.slug, '????', entry.key),
          ),
          entry.value,
        );
      }
      expect(StorefrontCategory.fromSlug('gand-e-afghani'), isNull);
    },
  );

  test('all exact website photography is packaged', () async {
    expect(storefrontHeroAssets, hasLength(3));
    for (final path in [
      ...storefrontHeroAssets,
      ...StorefrontCategory.values.map((c) => c.asset),
    ]) {
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(1000));
    }
  });

  test(
    'home fetches only one compact page and does not fetch categories',
    () async {
      final api = _MockApi();
      when(() => api.get('/catalog?per_page=8&page=1')).thenAnswer(
        (_) async => {
          'data': [item('first', 'women')],
        },
      );
      final container = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(api)],
      );
      addTearDown(container.dispose);
      final result = await container.read(homeCatalogProvider.future);
      expect(result.single.slug, 'first');
      verify(() => api.get('/catalog?per_page=8&page=1')).called(1);
      verifyNoMoreInteractions(api);
    },
  );

  test(
    'each category loads all matching pages, excluding unrelated products',
    () async {
      final api = _MockApi();
      final container = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(api)],
      );
      addTearDown(container.dispose);
      for (final category in StorefrontCategory.values) {
        final slug = category.slug;
        when(
          () => api.get('/catalog?per_page=48&page=1&category=$slug'),
        ).thenAnswer(
          (_) async => {
            'data': [item('$slug-1', slug), item('$slug-other', 'unrelated')],
            'meta': {'current_page': 1, 'last_page': 2, 'total': 3},
          },
        );
        when(
          () => api.get('/catalog?per_page=48&page=2&category=$slug'),
        ).thenAnswer(
          (_) async => {
            'data': [item('$slug-2', slug)],
            'meta': {'current_page': 2, 'last_page': 2, 'total': 3},
          },
        );
        final products = await container.read(
          departmentCatalogProvider(slug).future,
        );
        expect(products.map((p) => p.slug), ['$slug-1', '$slug-2']);
        expect(products.every((p) => p.categorySlug == slug), isTrue);
      }
    },
  );

  test(
    'chooses appropriately sized WebP and preserves the full product image',
    () {
      const full = 'https://kabulfit.com/images/full.png';
      const tiny = 'https://kabulfit.com/images/320.webp';
      const medium = 'https://kabulfit.com/images/640.webp';
      const big = 'https://kabulfit.com/images/1200.webp';
      final product = KabulProduct.fromJson({
        ...item('dress', 'women'),
        'primary_media': {
          'url': full,
          'sources': {'webp': '$big 1200w, $tiny 320w, $medium 640w'},
        },
      });
      expect(product.thumbnailUrl, medium);
      expect(product.imageUrl, full);
      expect(preferredProductThumbnail({'url': full}), isNull);
    },
  );
}
