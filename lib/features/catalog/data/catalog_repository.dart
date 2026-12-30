import '../../../core/network/api_client.dart';
import '../domain/catalog_models.dart';

class CatalogRepository {
  const CatalogRepository({required ApiClient client}) : _client = client;
  final ApiClient _client;

  Future<List<CatalogProduct>> products({Map<String, dynamic>? filters}) async {
    final response = await _client.get(_withQuery('/catalog', filters));
    return _list(response).map(CatalogProduct.fromJson).toList();
  }

  Future<CatalogProduct> product(
    String slug, {
    List<String> include = const [],
  }) async {
    final query = include.isEmpty ? '' : '?include=${include.join(',')}';
    final response = await _client.get('/products/$slug$query');
    return CatalogProduct.fromJson(_object(response));
  }

  Future<List<CatalogCategory>> categories() async {
    final response = await _client.get('/categories');
    return _list(response).map(CatalogCategory.fromJson).toList();
  }

  String _withQuery(String path, Map<String, dynamic>? filters) {
    if (filters == null || filters.isEmpty) return path;
    final values = filters.entries
        .where(
          (entry) => entry.value != null && entry.value.toString().isNotEmpty,
        )
        .map(
          (entry) =>
              '${Uri.encodeQueryComponent(entry.key)}=${Uri.encodeQueryComponent(entry.value.toString())}',
        )
        .join('&');
    return values.isEmpty ? path : '$path?$values';
  }

  List<Map<String, dynamic>> _list(Map<String, dynamic> response) {
    final value = response['data'];
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Map<String, dynamic> _object(Map<String, dynamic> response) {
    final value = response['data'];
    return value is Map ? Map<String, dynamic>.from(value) : response;
  }
}
