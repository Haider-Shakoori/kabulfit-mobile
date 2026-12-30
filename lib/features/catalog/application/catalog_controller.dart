import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/providers.dart';

import '../domain/catalog_models.dart';

final catalogControllerProvider =
    AsyncNotifierProvider<CatalogController, List<CatalogProduct>>(
      CatalogController.new,
    );

final productControllerProvider = FutureProvider.autoDispose
    .family<CatalogProduct, String>((ref, slug) async {
      final product = await ref
          .read(catalogRepositoryProvider)
          .product(slug, include: const ['media', 'variants']);
      if (ref.mounted) {
        // Keep only successful public product responses briefly, not
        // an unbounded family cache for every product ever opened.
        final link = ref.keepAlive();
        final timer = Timer(const Duration(minutes: 2), link.close);
        ref.onDispose(timer.cancel);
      }
      return product;
    });

final catalogCategoriesProvider = FutureProvider<List<CatalogCategory>>((ref) {
  return ref.read(catalogRepositoryProvider).categories();
});

class CatalogController extends AsyncNotifier<List<CatalogProduct>> {
  String? selectedCategory;
  int _requestGeneration = 0;

  @override
  Future<List<CatalogProduct>> build() =>
      ref.read(catalogRepositoryProvider).products();

  bool get canFilter => _requestGeneration > 0 || !state.isLoading;

  Future<void> refresh() => _load(selectedCategory, keepCurrent: true);

  Future<void> filterByCategory(String? slug) async {
    if (selectedCategory == slug && state.hasValue) return;
    selectedCategory = slug;
    await _load(slug);
  }

  Future<void> _load(String? slug, {bool keepCurrent = false}) async {
    final generation = ++_requestGeneration;
    if (!keepCurrent || !state.hasValue) state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref
          .read(catalogRepositoryProvider)
          .products(filters: slug == null ? null : {'category': slug}),
    );
    // A slow response for an older filter must not overwrite the latest one.
    if (ref.mounted && generation == _requestGeneration) state = result;
  }
}
