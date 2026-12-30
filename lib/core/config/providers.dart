import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/catalog/data/catalog_repository.dart';
import '../../features/commerce/data/commerce_repository.dart';
import '../device/device_identity.dart';
import '../network/api_client.dart';
import '../security/token_store.dart';
import 'app_config.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError('AppConfig was not provided at bootstrap.'),
);

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());
final deviceIdentityProvider = Provider<DeviceIdentity>(
  (ref) => DeviceIdentity(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    config: ref.watch(appConfigProvider),
    tokenStore: ref.watch(tokenStoreProvider),
  );
});

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(client: ref.watch(apiClientProvider));
});

final commerceRepositoryProvider = Provider<CommerceRepository>((ref) {
  return CommerceRepository(client: ref.watch(apiClientProvider));
});
