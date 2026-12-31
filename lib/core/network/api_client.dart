import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../config/app_config.dart';
import '../security/token_store.dart';
import 'api_exception.dart';
import 'retry_policy.dart';

class ApiClient {
  ApiClient({required AppConfig config, required TokenStore tokenStore})
    : _tokenStore = tokenStore,
      _dio = Dio(
        BaseOptions(
          baseUrl: config.apiBaseUrl.toString().replaceFirst(RegExp(r'/$'), ''),
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 20),
          sendTimeout: const Duration(seconds: 20),
          headers: const {'Accept': 'application/json'},
        ),
      ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            // Initialize package metadata once; avoid serial platform-channel
            // requests for each catalogue image or authenticated request.
            final versionFuture = _appVersion ??= _readAppVersion();
            final token = options.extra['publicCatalogRead'] == true
                ? null
                : await _tokenStore.read();
            options.headers.addAll({
              'Accept-Language': _supportedLocale(),
              'X-App-Version': await versionFuture,
              'User-Agent': 'KabulFitMobile/${await versionFuture}',
              if (token != null) 'Authorization': 'Bearer $token',
            });
            handler.next(options);
          } catch (error) {
            handler.reject(DioException(requestOptions: options, error: error));
          }
        },
        onError: (error, handler) async {
          // Only clear the exact rejected authenticated session, not a public
          // request or a newer login completed while this request was pending.
          if (error.response?.statusCode == 401) {
            final sent = error.requestOptions.headers['Authorization'];
            if (sent is String && sent.startsWith('Bearer ')) {
              try {
                final current = await _tokenStore.read();
                if (current != null && sent == 'Bearer $current') {
                  await _tokenStore.clear();
                }
              } catch (_) {
                // The original HTTP failure still needs to reach the caller.
              }
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  final TokenStore _tokenStore;
  Future<String>? _appVersion;

  Future<String> _readAppVersion() async {
    try {
      return (await PackageInfo.fromPlatform()).version;
    } catch (_) {
      // Metadata is informational, not an authentication credential.
      return 'unknown';
    }
  }

  Future<Map<String, dynamic>> get(String path) => _request('GET', path);

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
  }) => _request('POST', path, data: data);

  Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? data}) =>
      _request('PUT', path, data: data);

  Future<Map<String, dynamic>> delete(String path) => _request('DELETE', path);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final locale = _supportedLocale();
      final response = await _dio.request<Map<String, dynamic>>(
        '/$locale${path.startsWith('/') ? path : '/$path'}',
        data: data,
        options: Options(
          method: method,
          extra: {'publicCatalogRead': isPublicCatalogRead(method, path)},
        ),
      );
      return response.data ?? const {};
    } on DioException catch (error) {
      final body = error.response?.data;
      final map = body is Map<String, dynamic>
          ? body
          : const <String, dynamic>{};
      throw ApiException(
        error.response?.headers.value('cf-mitigated') == 'challenge'
            ? 'KabulFit API is temporarily unavailable. Please try again later.'
            : map['message'] as String? ?? 'Unable to connect to KabulFit.',
        statusCode: error.response?.statusCode,
        validationErrors: _validationErrors(map['errors']),
      );
    }
  }

  String _supportedLocale() {
    final locale = PlatformDispatcher.instance.locale.languageCode;
    return const {'en', 'fa', 'ps'}.contains(locale) ? locale : 'en';
  }

  Map<String, List<String>>? _validationErrors(Object? value) {
    if (value is! Map) return null;
    return value.map(
      (key, item) => MapEntry(
        key.toString(),
        item is List
            ? item.map((entry) => entry.toString()).toList()
            : [item.toString()],
      ),
    );
  }
}
