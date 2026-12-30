import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/providers.dart';

final measurementProfilesProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>(
      (ref) => ref.read(commerceRepositoryProvider).measurements(),
    );
final measurementDefinitionsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>(
      (ref, garmentType) => ref
          .read(commerceRepositoryProvider)
          .measurementDefinitions(garmentType),
    );
