import 'package:flutter_test/flutter_test.dart';
import 'package:kabulfit_mobile/core/network/api_client.dart';
import 'package:kabulfit_mobile/features/commerce/data/commerce_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockClient extends Mock implements ApiClient {}

void main() {
  late MockClient client;
  late CommerceRepository repository;
  const result = <String, dynamic>{
    'data': {'saved': true},
  };
  setUp(() {
    client = MockClient();
    repository = CommerceRepository(client: client);
  });

  test('account and address CRUD use the expected routes', () async {
    const address = <String, dynamic>{
      'recipient_name': 'Test',
      'country_code': 'AF',
      'city': 'Kabul',
      'phone': '0000000000',
      'address_line1': 'Synthetic',
    };
    when(() => client.get('/account')).thenAnswer((_) async => result);
    when(
      () => client.get('/account/addresses'),
    ).thenAnswer((_) async => result);
    when(
      () => client.post('/account/addresses', data: address),
    ).thenAnswer((_) async => result);
    when(
      () => client.put('/account/addresses/address-uuid', data: address),
    ).thenAnswer((_) async => result);
    when(
      () => client.delete('/account/addresses/address-uuid'),
    ).thenAnswer((_) async => result);
    await repository.account();
    await repository.addresses();
    await repository.addAddress(address);
    await repository.updateAddress('address-uuid', address);
    await repository.deleteAddress('address-uuid');
    verify(() => client.post('/account/addresses', data: address)).called(1);
    verify(
      () => client.put('/account/addresses/address-uuid', data: address),
    ).called(1);
    verify(() => client.delete('/account/addresses/address-uuid')).called(1);
  });

  test(
    'measurement definitions and profile CRUD preserve Cloudflare payload',
    () async {
      const profile = <String, dynamic>{
        'name': 'Profile',
        'garment_type': 'dress',
        'display_unit': 'cm',
        'measurements': {'waist': 80.0},
      };
      when(
        () =>
            client.get('/measurements/definitions?garment_type=dress&unit=cm'),
      ).thenAnswer((_) async => result);
      when(
        () => client.get('/measurement-profiles'),
      ).thenAnswer((_) async => result);
      when(
        () => client.post('/measurement-profiles', data: profile),
      ).thenAnswer((_) async => result);
      when(
        () => client.put('/measurement-profiles/profile-uuid', data: profile),
      ).thenAnswer((_) async => result);
      when(
        () => client.delete('/measurement-profiles/profile-uuid'),
      ).thenAnswer((_) async => result);
      await repository.measurementDefinitions('dress');
      await repository.measurements();
      await repository.createMeasurement(profile);
      await repository.updateMeasurement('profile-uuid', profile);
      await repository.deleteMeasurement('profile-uuid');
      verify(
        () => client.post('/measurement-profiles', data: profile),
      ).called(1);
      verify(
        () => client.put('/measurement-profiles/profile-uuid', data: profile),
      ).called(1);
      verify(
        () => client.delete('/measurement-profiles/profile-uuid'),
      ).called(1);
    },
  );

  test('cart requests use product slug and quantity', () async {
    const line = <String, dynamic>{'product_slug': 'blue-set', 'quantity': 1};
    when(() => client.get('/cart')).thenAnswer((_) async => result);
    when(
      () => client.post('/cart/items', data: line),
    ).thenAnswer((_) async => result);
    when(
      () => client.put('/cart/items/line-uuid', data: {'quantity': 2}),
    ).thenAnswer((_) async => result);
    when(
      () => client.delete('/cart/items/line-uuid'),
    ).thenAnswer((_) async => result);
    await repository.cart();
    await repository.addToCart(line);
    await repository.updateCartItem('line-uuid', 2);
    await repository.removeCartItem('line-uuid');
    verify(() => client.post('/cart/items', data: line)).called(1);
    verify(
      () => client.put('/cart/items/line-uuid', data: {'quantity': 2}),
    ).called(1);
    verify(() => client.delete('/cart/items/line-uuid')).called(1);
  });

  test('wishlist uses product_slug', () async {
    when(() => client.get('/wishlist')).thenAnswer((_) async => result);
    when(
      () => client.post('/wishlist', data: {'product_slug': 'blue-set'}),
    ).thenAnswer((_) async => result);
    when(
      () => client.delete('/wishlist/blue-set'),
    ).thenAnswer((_) async => result);
    await repository.wishlist();
    await repository.addToWishlist('blue-set');
    await repository.removeFromWishlist('blue-set');
    verify(
      () => client.post('/wishlist', data: {'product_slug': 'blue-set'}),
    ).called(1);
  });

  test('checkout sends the request ID and returns order reference', () async {
    const payload = <String, dynamic>{
      'address_uuid': 'address-uuid',
      'shipping_method': 'standard',
      'request_id': 'request-uuid',
      'coupon': 'QA',
    };
    when(() => client.get('/shipping-methods')).thenAnswer((_) async => result);
    when(() => client.post('/checkout', data: payload)).thenAnswer(
      (_) async => {
        'data': {'order_uuid': 'order-uuid', 'order_number': 'QA-1'},
      },
    );
    await repository.shippingMethods();
    final response = await repository.checkout(payload);
    expect(response['data'], {
      'order_uuid': 'order-uuid',
      'order_number': 'QA-1',
    });
    verify(() => client.post('/checkout', data: payload)).called(1);
  });

  test('loads order list, detail and tracking by UUID', () async {
    when(() => client.get('/orders')).thenAnswer((_) async => {'data': []});
    when(
      () => client.get('/orders/order-uuid'),
    ).thenAnswer((_) async => result);
    when(
      () => client.get('/orders/order-uuid/tracking'),
    ).thenAnswer((_) async => {'data': []});
    await repository.orders();
    await repository.order('order-uuid');
    final response = await repository.tracking('order-uuid');
    expect(response['data'], isEmpty);
  });

  test(
    'tailoring adds exactly one customized item to the Cloudflare cart',
    () async {
      const data = <String, dynamic>{
        'product_slug': 'blue-set',
        'measurement_profile_uuid': 'profile-uuid',
        'notes': 'QA',
      };
      when(() => client.get('/tailoring')).thenAnswer((_) async => result);
      when(
        () => client.get('/tailoring/tailoring-uuid'),
      ).thenAnswer((_) async => result);
      when(
        () => client.post('/cart/items', data: {...data, 'quantity': 1}),
      ).thenAnswer((_) async => result);
      await repository.tailoring();
      await repository.tailoringDetails('tailoring-uuid');
      await repository.tailoringRequest(data);
      verify(
        () => client.post('/cart/items', data: {...data, 'quantity': 1}),
      ).called(1);
    },
  );
}
