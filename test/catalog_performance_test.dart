import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kabulfit_mobile/core/config/providers.dart';
import 'package:kabulfit_mobile/core/network/api_exception.dart';
import 'package:kabulfit_mobile/core/network/retry_policy.dart';
import 'package:kabulfit_mobile/features/catalog/application/catalog_controller.dart';
import 'package:kabulfit_mobile/features/catalog/data/catalog_repository.dart';
import 'package:kabulfit_mobile/features/catalog/domain/catalog_models.dart';
import 'package:mocktail/mocktail.dart';

class MockCatalog extends Mock implements CatalogRepository {}

CatalogProduct item(String slug) => CatalogProduct(
  slug: slug,
  sku: slug,
  name: slug,
  priceMinor: 100,
  currency: 'USD',
  stockAvailable: 1,
  inStock: true,
);

void main() {
  test('persistent HTTP and timeout failures do not silently retry', () {
    for (final code in [400, 401, 403, 404, 422, 429, null]) {
      expect(appProviderRetry(0, ApiException('QA', statusCode: code)), isNull);
    }
    expect(
      appProviderRetry(0, const ApiException('QA', statusCode: 503)),
      const Duration(milliseconds: 400),
    );
    expect(
      appProviderRetry(1, const ApiException('QA', statusCode: 503)),
      isNull,
    );
  });

  test(
    'public catalogue reads skip secure token access, private and mutating routes do not',
    () {
      expect(isPublicCatalogRead('GET', '/catalog?per_page=12'), isTrue);
      expect(
        isPublicCatalogRead('GET', '/products/blue-set?include=media,variants'),
        isTrue,
      );
      expect(isPublicCatalogRead('GET', '/categories'), isTrue);
      expect(
        isPublicCatalogRead(
          'GET',
          '/measurements/definitions?garment_type=dress',
        ),
        isTrue,
      );
      expect(isPublicCatalogRead('GET', '/account'), isFalse);
      expect(isPublicCatalogRead('GET', '/cart'), isFalse);
      expect(isPublicCatalogRead('POST', '/catalog'), isFalse);
      expect(isPublicCatalogRead('GET', '/products/blue-set/private'), isFalse);
    },
  );

  test(
    'responsive media picks the smallest valid WebP and falls back to original',
    () {
      const media = CatalogMedia(
        url: 'https://kabulfit.com/original.jpg',
        webpSources:
            'https://kabulfit.com/960.webp 960w, https://kabulfit.com/240.webp 240w, https://kabulfit.com/480.webp 480w, invalid 400w',
      );
      expect(media.urlForWidth(216), 'https://kabulfit.com/240.webp');
      expect(media.urlForWidth(400), 'https://kabulfit.com/480.webp');
      expect(media.urlForWidth(1200), 'https://kabulfit.com/960.webp');
      expect(
        const CatalogMedia(
          url: 'original',
          webpSources: 'http://bad.test/file 300w',
        ).urlForWidth(200),
        'original',
      );
    },
  );

  test(
    'slower obsolete category response cannot overwrite newer results',
    () async {
      final repo = MockCatalog();
      final first = Completer<List<CatalogProduct>>();
      final second = Completer<List<CatalogProduct>>();
      when(() => repo.products()).thenAnswer((_) async => [item('initial')]);
      when(
        () => repo.products(filters: {'category': 'a'}),
      ).thenAnswer((_) => first.future);
      when(
        () => repo.products(filters: {'category': 'b'}),
      ).thenAnswer((_) => second.future);
      final container = ProviderContainer(
        overrides: [catalogRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      await container.read(catalogControllerProvider.future);
      final controller = container.read(catalogControllerProvider.notifier);
      final requestA = controller.filterByCategory('a');
      final requestB = controller.filterByCategory('b');
      second.complete([item('b')]);
      await requestB;
      first.complete([item('a')]);
      await requestA;
      expect(container.read(catalogControllerProvider).value!.single.slug, 'b');
    },
  );
}
