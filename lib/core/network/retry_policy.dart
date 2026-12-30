import 'api_exception.dart';

/// Provider retries are for read-only load failures, not mutating actions.
/// Don't retry permanent HTTP failures or slow transport failures behind the
/// user's back. One short retry is useful for a temporary server failure.
Duration? appProviderRetry(int retryCount, Object error) {
  if (retryCount != 0 || error is! ApiException) return null;
  final status = error.statusCode;
  if (status == null || status < 500 || status > 599) return null;
  return const Duration(milliseconds: 400);
}

/// These routes expose public catalogue data. Avoid a Keychain read and
/// sending an account token for each independent public catalogue fetch.
bool isPublicCatalogRead(String method, String path) {
  if (method.toUpperCase() != 'GET') return false;
  final route = Uri.tryParse(path)?.path ?? '';
  return route == '/catalog' ||
      route == '/categories' ||
      route == '/measurements/definitions' ||
      RegExp(r'^/products/[^/]+$').hasMatch(route);
}
