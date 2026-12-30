import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/config/providers.dart';
import 'core/network/retry_policy.dart';

Future<void> bootstrap(AppConfig config) async {
  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      FlutterError.onError = FlutterError.presentError;

      runApp(
        ProviderScope(
          overrides: [appConfigProvider.overrideWithValue(config)],
          retry: appProviderRetry,
          child: const KabulFitApp(),
        ),
      );
    },
    (error, stackTrace) {
      // Provider-specific crash reporting is attached only after consent.
      debugPrint('Unhandled application error: $error');
    },
  );
}
