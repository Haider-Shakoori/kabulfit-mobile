import 'package:flutter_test/flutter_test.dart';
import 'package:kabulfit_mobile/core/network/api_client.dart';
import 'package:kabulfit_mobile/features/catalog/data/catalog_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockClient extends Mock implements ApiClient {}

void main() {
  late MockClient client;
  late CatalogRepository repository;
  setUp(() {
    client = MockClient();
    repository = CatalogRepository(client: client);
  });

  test('maps Laravel catalog resources', () async {
    when(() => client.get('/catalog?sort=featured')).thenAnswer(
      (_) async => {
        'data': [
          {
            'slug': 'blue-set',
            'sku': 'B-1',
            'name': 'Blue Set',
            'price': {'minor': 22900, 'currency': 'USD'},
            'stock': {'available': 4, 'in_stock': true},
            'category': {'slug': 'sets', 'name': 'Sets'},
          },
        ],
      },
    );
    final products = await repository.products(filters: {'sort': 'featured'});
    expect(products.single.name, 'Blue Set');
    expect(products.single.priceMinor, 22900);
    expect(products.single.category?.slug, 'sets');
  });

  test('requests product details with expansions', () async {
    when(
      () => client.get('/products/blue-set?include=media,variants'),
    ).thenAnswer(
      (_) async => {
        'data': {'slug': 'blue-set', 'sku': 'B-1', 'name': 'Blue Set'},
      },
    );
    final product = await repository.product(
      'blue-set',
      include: ['media', 'variants'],
    );
    expect(product.slug, 'blue-set');
    verify(
      () => client.get('/products/blue-set?include=media,variants'),
    ).called(1);
  });
}
