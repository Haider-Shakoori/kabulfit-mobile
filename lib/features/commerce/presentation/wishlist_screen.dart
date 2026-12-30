import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../application/commerce_controller.dart';

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context);
    final wishlist = ref.watch(wishlistProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.text('wishlist'))),
      body: wishlist.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text(e.toString()),
        data: (response) {
          final items = response['data'] is List
              ? response['data'] as List
              : const [];
          return items.isEmpty
              ? Center(child: Text(s.text('emptyWishlist')))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final item = items[i] is Map
                        ? Map<String, dynamic>.from(items[i] as Map)
                        : const <String, dynamic>{};
                    return ListTile(
                      title: Text(
                        item['name'] as String? ??
                            item['slug'] as String? ??
                            '',
                      ),
                      subtitle: Text(item['slug'] as String? ?? ''),
                    );
                  },
                );
        },
      ),
    );
  }
}
