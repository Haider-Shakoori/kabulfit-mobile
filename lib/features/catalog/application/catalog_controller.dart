import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/providers.dart';

import '../domain/catalog_models.dart';

final catalogControllerProvider =
    AsyncNotifierProvider<CatalogController, List<CatalogProduct>>(
      CatalogController.new,
    );

final productControllerProvider = FutureProvider.family<CatalogProduct, String>(
  (ref, slug) {
    return ref
        .read(catalogRepositoryProvider)
        .product(slug, include: const ['media', 'variants']);
  },
);

final catalogCategoriesProvider = FutureProvider<List<CatalogCategory>>((ref) {
  return ref.read(catalogRepositoryProvider).categories();
});

class CatalogController extends AsyncNotifier<List<CatalogProduct>> {
  String? selectedCategory;

  @override
  Future<List<CatalogProduct>> build() =>
      ref.read(catalogRepositoryProvider).products();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(catalogRepositoryProvider)
          .products(
            filters: selectedCategory == null
                ? null
                : {'category': selectedCategory},
          ),
    );
  }

  Future<void> filterByCategory(String? slug) async {
    selectedCategory = slug;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(catalogRepositoryProvider)
          .products(filters: slug == null ? null : {'category': slug}),
    );
  }
}
