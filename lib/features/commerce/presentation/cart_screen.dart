import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../application/commerce_controller.dart';
import 'commerce_ui.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});
  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  bool _busy = false;

  Future<void> _change(String uuid, int? quantity) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final repository = ref.read(commerceRepositoryProvider);
      if (quantity == null) {
        await repository.removeCartItem(uuid);
      } else {
        await repository.updateCartItem(uuid, quantity);
      }
      if (mounted) {
        ref.invalidate(cartProvider);
      }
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
      appBar: AppBar(title: Text(s.text('cart'))),
      body: ref
          .watch(cartProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(errorMessage(error, s)),
                  TextButton(
                    onPressed: () => ref.invalidate(cartProvider),
                    child: Text(s.text('retry')),
                  ),
                ],
              ),
            ),
            data: (response) {
              final data = objectData(response);
              final items = rowsData(data['items']);
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(cartProvider);
                  await ref.read(cartProvider.future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (items.isEmpty) Center(child: Text(s.text('emptyCart'))),
                    for (final item in items)
                      Card(
                        child: ListTile(
                          title: Text('${item['name'] ?? item['sku'] ?? ''}'),
                          subtitle: Text(
                            '${s.text('quantity')}: ${item['quantity'] ?? 0}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed:
                                    _busy ||
                                        item['uuid'] is! String ||
                                        (item['quantity'] as num? ?? 0) <= 1
                                    ? null
                                    : () => _change(
                                        item['uuid'] as String,
                                        (item['quantity'] as num).toInt() - 1,
                                      ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed:
                                    _busy ||
                                        item['uuid'] is! String ||
                                        (item['quantity'] as num? ?? 0) >= 99 ||
                                        item['tailoring_request_id'] != null ||
                                        item['tailoring'] != null
                                    ? null
                                    : () => _change(
                                        item['uuid'] as String,
                                        (item['quantity'] as num).toInt() + 1,
                                      ),
                              ),
                              IconButton(
                                tooltip: s.text('delete'),
                                icon: const Icon(Icons.delete_outline),
                                onPressed: _busy || item['uuid'] is! String
                                    ? null
                                    : () =>
                                          _change(item['uuid'] as String, null),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (items.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () => context.push('/checkout'),
                        child: Text(s.text('checkout')),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
    );
  }
}
