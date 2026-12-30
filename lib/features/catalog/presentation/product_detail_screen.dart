import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../auth/application/auth_controller.dart';
import '../../commerce/application/commerce_controller.dart';
import '../../commerce/presentation/commerce_ui.dart';
import '../application/catalog_controller.dart';
import '../domain/catalog_models.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({required this.slug, super.key});
  final String slug;
  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  String? _selection;
  bool _busy = false;

  Future<void> _save(CatalogProduct item, {required bool wishlist}) async {
    if (_busy) return;
    if (ref.read(authControllerProvider).value == null) {
      context.push('/login');
      return;
    }
    setState(() => _busy = true);
    try {
      final repository = ref.read(commerceRepositoryProvider);
      if (wishlist) {
        await repository.addToWishlist(item.slug);
        if (mounted) ref.invalidate(wishlistProvider);
      } else {
        await repository.addToCart({
          'product_slug': item.slug,
          'quantity': 1,
          if (item.variants.isNotEmpty)
            'variant_sku': _selection
          else if (item.sizeOptions.isNotEmpty)
            'size_code': _selection,
        });
        if (mounted) ref.invalidate(cartProvider);
      }
      if (mounted) context.push(wishlist ? '/wishlist' : '/cart');
    } catch (error) {
      if (mounted) showRequestError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.text('product')),
        actions: [
          IconButton(
            tooltip: s.text('cart'),
            onPressed: () => context.push('/cart'),
            icon: const Icon(Icons.shopping_cart_outlined),
          ),
        ],
      ),
      body: ref
          .watch(productControllerProvider(widget.slug))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(errorMessage(error, s)),
              ),
            ),
            data: (item) {
              final variants = item.variants
                  .where((v) => v.inStock && v.sku.isNotEmpty)
                  .toList();
              final options = item.variants.isNotEmpty
                  ? variants.map((v) => v.sku).toSet()
                  : item.sizeOptions.toSet();
              final needsOption =
                  item.variants.isNotEmpty || item.sizeOptions.isNotEmpty;
              final valid = !needsOption || options.contains(_selection);
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (item.primaryMedia != null &&
                      item.primaryMedia!.url.isNotEmpty)
                    Image.network(
                      item.primaryMedia!.url,
                      height: 280,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(
                        height: 280,
                        child: Icon(Icons.broken_image, size: 64),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    item.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${item.priceMinor / 100} ${item.currency}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  Text(item.description ?? item.shortDescription ?? ''),
                  const SizedBox(height: 20),
                  Text(
                    s.text(item.inStock ? 'inStock' : 'outOfStock'),
                    style: TextStyle(
                      color: item.inStock ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (needsOption) ...[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: valid ? _selection : null,
                      decoration: InputDecoration(
                        labelText: s.text(
                          item.variants.isNotEmpty ? 'variant' : 'sizes',
                        ),
                      ),
                      isExpanded: true,
                      items: options
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(
                                item.variants.isNotEmpty
                                    ? variants
                                          .firstWhere((v) => v.sku == value)
                                          .label
                                    : value,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _selection = v),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy || !item.inStock || !valid
                        ? null
                        : () => _save(item, wishlist: false),
                    child: Text(s.text('addToCart')),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : () => _save(item, wishlist: true),
                    child: Text(s.text('wishlist')),
                  ),
                  if (item.tailoringEnabled)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => context.push('/tailoring/new'),
                      child: Text(s.text('newTailoring')),
                    ),
                ],
              );
            },
          ),
    );
  }
}
