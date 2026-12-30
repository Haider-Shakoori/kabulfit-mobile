import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../application/catalog_controller.dart';
import '../domain/catalog_models.dart';
import 'catalog_image.dart';

class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final catalog = ref.watch(catalogControllerProvider);
    final categories = ref.watch(catalogCategoriesProvider);
    final controller = ref.read(catalogControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.text('shop')),
        actions: [
          IconButton(
            tooltip: strings.text('cart'),
            onPressed: () => context.push('/cart'),
            icon: const Icon(Icons.shopping_cart_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 58,
            child: categories.when(
              data: (items) => ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: items.length + 1,
                itemBuilder: (context, index) {
                  final category = index == 0 ? null : items[index - 1];
                  final slug = category?.slug;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(category?.name ?? strings.text('all')),
                      selected: controller.selectedCategory == slug,
                      onSelected: !controller.canFilter
                          ? null
                          : (_) => controller.filterByCategory(slug),
                    ),
                  );
                },
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(catalogCategoriesProvider),
                child: Text(strings.text('retry')),
              ),
            ),
          ),
          if (catalog.isLoading) const LinearProgressIndicator(),
          Expanded(
            child: catalog.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ErrorView(
                message: error.toString(),
                onRetry: controller.refresh,
                label: strings.text('retry'),
              ),
              data: (products) => RefreshIndicator(
                onRefresh: controller.refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  itemCount: products.isEmpty ? 1 : products.length,
                  itemBuilder: (context, index) {
                    if (products.isEmpty) {
                      return SizedBox(
                        height: 180,
                        child: Center(child: Text(strings.text('noProducts'))),
                      );
                    }
                    final product = products[index];
                    return Padding(
                      key: ValueKey(product.slug),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ProductTile(product: product),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.product});
  final CatalogProduct product;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      onTap: () => context.push('/shop/${product.slug}'),
      contentPadding: const EdgeInsets.all(12),
      leading: SizedBox(
        width: 72,
        height: 72,
        child: product.primaryMedia == null
            ? const Icon(Icons.checkroom, size: 40)
            : CatalogImage(media: product.primaryMedia!, width: 72, height: 72),
      ),
      title: Text(product.name),
      subtitle: Text('${product.priceMinor / 100} ${product.currency}'),
      trailing: product.inStock
          ? const Icon(Icons.check_circle_outline, color: Colors.green)
          : const Icon(Icons.remove_circle_outline),
    ),
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onRetry,
    required this.label,
  });
  final String message;
  final VoidCallback onRetry;
  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: Text(label)),
        ],
      ),
    ),
  );
}
