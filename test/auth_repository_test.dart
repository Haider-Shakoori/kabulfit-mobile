import 'package:flutter_test/flutter_test.dart';
import 'package:kabulfit_mobile/core/device/device_identity.dart';
import 'package:kabulfit_mobile/core/network/api_client.dart';
import 'package:kabulfit_mobile/core/network/api_exception.dart';
import 'package:kabulfit_mobile/core/security/token_store.dart';
import 'package:kabulfit_mobile/features/auth/data/auth_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockClient extends Mock implements ApiClient {}

class MockTokens extends Mock implements TokenStore {}

class MockDevice extends Mock implements DeviceIdentity {}

void main() {
  late MockClient client;
  late MockTokens tokens;
  late MockDevice device;
  late AuthRepository repository;
  const user = {'uuid': 'synthetic-user', 'email': 'test@example.invalid'};
  setUp(() {
    client = MockClient();
    tokens = MockTokens();
    device = MockDevice();
    repository = AuthRepository(
      client: client,
      tokenStore: tokens,
      deviceIdentity: device,
    );
    when(() => device.payload()).thenAnswer(
      (_) async => {
        'device_uuid': 'synthetic-device',
        'device_name': 'Test',
        'platform': 'android',
      },
    );
    when(() => tokens.write(any())).thenAnswer((_) async {});
    when(() => tokens.clear()).thenAnswer((_) async {});
  });
  test('accepts the nested Laravel and Worker mobile login contract', () async {
    when(() => client.post('/auth/login', data: any(named: 'data'))).thenAnswer(
      (_) async => {
        'data': {'token': 'synthetic-token', 'user': user},
        'error': null,
      },
    );
    final session = await repository.signIn(
      email: user['email']!,
      password: 'synthetic-only',
    );
    expect(session.userUuid, user['uuid']);
    verify(() => tokens.write('synthetic-token')).called(1);
    final sent =
        verify(
              () => client.post('/auth/login', data: captureAny(named: 'data')),
            ).captured.single
            as Map<String, dynamic>;
    expect(sent['platform'], 'android');
    expect(sent['device_uuid'], 'synthetic-device');
  });
  test('register uses device identity and password confirmation', () async {
    when(
      () => client.post('/auth/register', data: any(named: 'data')),
    ).thenAnswer(
      (_) async => {
        'data': {'token': 'synthetic-token', 'user': user},
      },
    );
    await repository.register(
      name: 'QA',
      email: user['email']!,
      password: 'synthetic-pass',
      passwordConfirmation: 'synthetic-pass',
    );
    final sent =
        verify(
              () => client.post(
                '/auth/register',
                data: captureAny(named: 'data'),
              ),
            ).captured.single
            as Map<String, dynamic>;
    expect(sent['password_confirmation'], 'synthetic-pass');
    expect(sent['platform'], 'android');
    verify(() => tokens.write('synthetic-token')).called(1);
  });
  test('reset and verification use the documented auth endpoints', () async {
    when(
      () =>
          client.post('/auth/forgot-password', data: {'email': user['email']}),
    ).thenAnswer((_) async => {});
    when(
      () => client.post('/auth/reset-password', data: any(named: 'data')),
    ).thenAnswer((_) async => {});
    when(
      () => client.post('/auth/email/verification-notification'),
    ).thenAnswer((_) async => {});
    await repository.requestPasswordReset(user['email']!);
    await repository.resetPassword(
      token: 'qa-token',
      email: user['email']!,
      password: 'new-password',
      confirmation: 'new-password',
    );
    await repository.sendVerificationNotification();
    verify(
      () =>
          client.post('/auth/forgot-password', data: {'email': user['email']}),
    ).called(1);
    verify(
      () => client.post(
        '/auth/reset-password',
        data: {
          'token': 'qa-token',
          'email': user['email'],
          'password': 'new-password',
          'password_confirmation': 'new-password',
        },
      ),
    ).called(1);
    verify(
      () => client.post('/auth/email/verification-notification'),
    ).called(1);
  });
  test('restores a migrated token using the account contract', () async {
    when(
      () => tokens.read(),
    ).thenAnswer((_) async => 'synthetic-imported-token');
    when(() => client.get('/account')).thenAnswer((_) async => {'data': user});
    expect((await repository.restore())?.email, user['email']);
    verifyNever(() => tokens.clear());
  });
  test('clears an expired token when restore fails', () async {
    when(
      () => tokens.read(),
    ).thenAnswer((_) async => 'synthetic-expired-token');
    when(
      () => client.get('/account'),
    ).thenThrow(const ApiException('Expired token', statusCode: 401));
    expect(await repository.restore(), isNull);
    verify(() => tokens.clear()).called(1);
  });
  test(
    'retains the token when Cloudflare challenges account restore',
    () async {
      when(() => tokens.read()).thenAnswer((_) async => 'synthetic-token');
      when(
        () => client.get('/account'),
      ).thenThrow(const ApiException('Challenge', statusCode: 403));
      await expectLater(repository.restore(), throwsA(isA<ApiException>()));
      verifyNever(() => tokens.clear());
    },
  );
  test(
    'logout clears local credentials even during a network failure',
    () async {
      when(() => client.post('/auth/logout')).thenThrow(Exception('offline'));
      await expectLater(repository.signOut(), throwsException);
      verify(() => tokens.clear()).called(1);
    },
  );
}
