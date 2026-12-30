import 'package:flutter_test/flutter_test.dart';
import 'package:kabulfit_mobile/core/config/app_config.dart';

void main() {
  test('development defaults to the Cloudflare KabulFit API', () {
    final config = AppConfig.fromEnvironment(AppFlavor.dev);
    expect(config.apiBaseUrl.toString(), 'https://kabulfit.com/api/v1');
  });

  test('staging defaults to the Cloudflare KabulFit API', () {
    expect(
      AppConfig.fromEnvironment(AppFlavor.staging).apiBaseUrl.toString(),
      'https://kabulfit.com/api/v1',
    );
  });

  test('production defaults to the Cloudflare KabulFit API', () {
    expect(
      AppConfig.fromEnvironment(AppFlavor.production).apiBaseUrl.toString(),
      'https://kabulfit.com/api/v1',
    );
  });
}
