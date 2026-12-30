import '../../../core/network/api_client.dart';

class CommerceRepository {
  const CommerceRepository({required ApiClient client}) : _client = client;
  final ApiClient _client;

  Future<Map<String, dynamic>> account() => _client.get('/account');
  Future<Map<String, dynamic>> addresses() => _client.get('/account/addresses');
  Future<Map<String, dynamic>> addAddress(Map<String, dynamic> data) =>
      _client.post('/account/addresses', data: data);
  Future<Map<String, dynamic>> updateAddress(
    String uuid,
    Map<String, dynamic> data,
  ) => _client.put('/account/addresses/$uuid', data: data);
  Future<Map<String, dynamic>> deleteAddress(String uuid) =>
      _client.delete('/account/addresses/$uuid');

  Future<Map<String, dynamic>> measurements() =>
      _client.get('/measurement-profiles');
  Future<Map<String, dynamic>> measurementDefinitions(
    String garmentType, {
    String unit = 'cm',
  }) => _client.get(
    '/measurements/definitions?garment_type=$garmentType&unit=$unit',
  );
  Future<Map<String, dynamic>> createMeasurement(Map<String, dynamic> data) =>
      _client.post('/measurement-profiles', data: data);
  Future<Map<String, dynamic>> updateMeasurement(
    String uuid,
    Map<String, dynamic> data,
  ) => _client.put('/measurement-profiles/$uuid', data: data);
  Future<Map<String, dynamic>> deleteMeasurement(String uuid) =>
      _client.delete('/measurement-profiles/$uuid');

  Future<Map<String, dynamic>> cart() => _client.get('/cart');
  Future<Map<String, dynamic>> addToCart(Map<String, dynamic> data) =>
      _client.post('/cart/items', data: data);
  Future<Map<String, dynamic>> updateCartItem(String uuid, int quantity) =>
      _client.put('/cart/items/$uuid', data: {'quantity': quantity});
  Future<Map<String, dynamic>> removeCartItem(String uuid) =>
      _client.delete('/cart/items/$uuid');
  Future<Map<String, dynamic>> wishlist() => _client.get('/wishlist');
  Future<Map<String, dynamic>> addToWishlist(String slug) =>
      _client.post('/wishlist', data: {'product_slug': slug});
  Future<Map<String, dynamic>> removeFromWishlist(String slug) =>
      _client.delete('/wishlist/$slug');
  Future<Map<String, dynamic>> shippingMethods() =>
      _client.get('/shipping-methods');
  Future<Map<String, dynamic>> checkout(Map<String, dynamic> data) =>
      _client.post('/checkout', data: data);

  Future<Map<String, dynamic>> orders() => _client.get('/orders');
  Future<Map<String, dynamic>> order(String uuid) =>
      _client.get('/orders/$uuid');
  Future<Map<String, dynamic>> tracking(String uuid) =>
      _client.get('/orders/$uuid/tracking');
  Future<Map<String, dynamic>> events() => _client.get('/events');

  Future<Map<String, dynamic>> tailoring() => _client.get('/tailoring');
  Future<Map<String, dynamic>> tailoringRequest(Map<String, dynamic> data) =>
      _client.post('/cart/items', data: {...data, 'quantity': 1});
  Future<Map<String, dynamic>> tailoringDetails(String uuid) =>
      _client.get('/tailoring/$uuid');
}
