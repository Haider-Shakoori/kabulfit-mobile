import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/providers.dart';

final cartProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  return ref.read(commerceRepositoryProvider).cart();
});

final accountProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  return ref.read(commerceRepositoryProvider).account();
});

final addressesProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) {
  return ref.read(commerceRepositoryProvider).addresses();
});
final wishlistProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.read(commerceRepositoryProvider).wishlist(),
);
final shippingMethodsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>(
      (ref) => ref.read(commerceRepositoryProvider).shippingMethods(),
    );
final ordersProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.read(commerceRepositoryProvider).orders(),
);
final orderProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>(
      (ref, uuid) => ref.read(commerceRepositoryProvider).order(uuid),
    );
final orderTrackingProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>(
      (ref, uuid) => ref.read(commerceRepositoryProvider).tracking(uuid),
    );
final tailoringProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.read(commerceRepositoryProvider).tailoring(),
);

final tailoringDetailsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>(
      (ref, uuid) =>
          ref.read(commerceRepositoryProvider).tailoringDetails(uuid),
    );
