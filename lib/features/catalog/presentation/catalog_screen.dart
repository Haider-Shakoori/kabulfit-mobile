import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../application/catalog_controller.dart';
import '../domain/catalog_models.dart';

class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final catalog = ref.watch(catalogControllerProvider);
    final categories = ref.watch(catalogCategoriesProvider);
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
      body: catalog.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorView(
          message: error.toString(),
          onRetry: () => ref.read(catalogControllerProvider.notifier).refresh(),
          label: strings.text('retry'),
        ),
        data: (products) => RefreshIndicator(
          onRefresh: () =>
              ref.read(catalogControllerProvider.notifier).refresh(),
          child: ListView(
            children: [
              SizedBox(
                height: 58,
                child: categories.when(
                  data: (items) => ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    children: [
                      ChoiceChip(
                        label: Text(strings.text('all')),
                        selected:
                            ref
                                .read(catalogControllerProvider.notifier)
                                .selectedCategory ==
                            null,
                        onSelected: (_) => ref
                            .read(catalogControllerProvider.notifier)
                            .filterByCategory(null),
                      ),
                      ...items.map(
                        (category) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ChoiceChip(
                            label: Text(category.name),
                            selected:
                                ref
                                    .read(catalogControllerProvider.notifier)
                                    .selectedCategory ==
                                category.slug,
                            onSelected: (_) => ref
                                .read(catalogControllerProvider.notifier)
                                .filterByCategory(category.slug),
                          ),
                        ),
                      ),
                    ],
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ),
              if (products.isEmpty)
                SizedBox(
                  height: 180,
                  child: Center(child: Text(strings.text('noProducts'))),
                )
              else
                ...products.asMap().entries.map(
                  (entry) => Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      entry.key == 0 ? 8 : 0,
                      16,
                      12,
                    ),
                    child: _ProductTile(product: entry.value),
                  ),
                ),
            ],
          ),
        ),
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
            : Image.network(
                product.primaryMedia!.url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
              ),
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
