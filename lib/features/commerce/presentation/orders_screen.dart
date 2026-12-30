import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/app_localizations.dart';
import '../application/commerce_controller.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context);
    final orders = ref.watch(ordersProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.text('orders'))),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text(e.toString()),
        data: (response) {
          final items = response['data'] is List
              ? response['data'] as List
              : const [];
          return items.isEmpty
              ? Center(child: Text(s.text('noOrders')))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final row = items[i] is Map
                        ? Map<String, dynamic>.from(items[i] as Map)
                        : const <String, dynamic>{};
                    final uuid = row['uuid'] as String? ?? '';
                    return Card(
                      child: ListTile(
                        title: Text(row['number'] as String? ?? uuid),
                        subtitle: Text(
                          '${row['status'] ?? ''} · ${row['payment_status'] ?? ''}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: uuid.isEmpty
                            ? null
                            : () => context.push('/orders/$uuid'),
                      ),
                    );
                  },
                );
        },
      ),
    );
  }
}

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({required this.uuid, super.key});
  final String uuid;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context);
    final order = ref.watch(orderProvider(uuid));
    final tracking = ref.watch(orderTrackingProvider(uuid));
    return Scaffold(
      appBar: AppBar(title: Text(s.text('orderDetails'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          order.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(e.toString()),
            data: (response) {
              final row = response['data'] is Map
                  ? Map<String, dynamic>.from(response['data'] as Map)
                  : response;
              return Card(
                child: ListTile(
                  title: Text(row['number'] as String? ?? uuid),
                  subtitle: Text(
                    '${row['status'] ?? ''} · ${row['payment_status'] ?? ''}',
                  ),
                  trailing: Text(
                    '${row['total_minor'] ?? 0} ${row['currency'] ?? ''}',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          Text(
            s.text('tracking'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          tracking.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(e.toString()),
            data: (response) {
              final items = response['data'] is List
                  ? response['data'] as List
                  : const [];
              return items.isEmpty
                  ? Text(s.text('noTracking'))
                  : Column(
                      children: items.map((item) {
                        final row = item is Map
                            ? Map<String, dynamic>.from(item)
                            : const <String, dynamic>{};
                        return ListTile(
                          title: Text(row['status'] as String? ?? ''),
                          subtitle: Text(row['occurred_at'] as String? ?? ''),
                        );
                      }).toList(),
                    );
            },
          ),
        ],
      ),
    );
  }
}
