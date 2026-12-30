import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kabulfit_mobile/core/config/providers.dart';
import 'package:kabulfit_mobile/core/localization/app_localizations.dart';
import 'package:kabulfit_mobile/features/commerce/data/commerce_repository.dart';
import 'package:kabulfit_mobile/features/commerce/presentation/account_screen.dart';
import 'package:kabulfit_mobile/features/commerce/presentation/measurements_screen.dart';
import 'package:mocktail/mocktail.dart';

class MockCommerce extends Mock implements CommerceRepository {}

Widget app(MockCommerce repository, Widget home) => ProviderScope(
  overrides: [commerceRepositoryProvider.overrideWithValue(repository)],
  child: MaterialApp(
    localizationsDelegates: const [AppLocalizations.delegate],
    home: home,
  ),
);

void main() {
  late MockCommerce repo;
  const saved = <String, dynamic>{
    'data': {'saved': true},
  };
  setUp(() => repo = MockCommerce());

  testWidgets(
    'address add validates, saves and refreshes; edit and delete are visible',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const row = <String, dynamic>{
        'uuid': 'address-id',
        'label': 'Home',
        'recipient_name': 'QA',
        'phone': '000000',
        'country_code': 'AF',
        'city': 'Kabul',
        'address_line1': 'Test site',
      };
      when(() => repo.account()).thenAnswer(
        (_) async => {
          'data': {'name': 'QA'},
        },
      );
      when(() => repo.addresses()).thenAnswer(
        (_) async => {
          'data': [row],
        },
      );
      when(() => repo.addAddress(any())).thenAnswer((_) async => saved);
      when(
        () => repo.updateAddress('address-id', any()),
      ).thenAnswer((_) async => saved);
      when(
        () => repo.deleteAddress('address-id'),
      ).thenAnswer((_) async => saved);
      await tester.pumpWidget(app(repo, const AccountScreen()));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Edit address'), findsOneWidget);
      expect(find.byTooltip('Delete address'), findsOneWidget);
      await tester.tap(find.text('Add address'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('This field is required.'), findsWidgets);
      verifyNever(() => repo.addAddress(any()));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), 'New QA');
      await tester.enterText(fields.at(2), '0000000000');
      await tester.enterText(fields.at(4), 'Kabul');
      await tester.enterText(fields.at(6), 'Test lane');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      verify(() => repo.addAddress(any())).called(1);
      await tester.tap(find.byTooltip('Edit address'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(4), 'New city');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      verify(() => repo.updateAddress('address-id', any())).called(1);
      await tester.tap(find.byTooltip('Delete address'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      verify(() => repo.deleteAddress('address-id')).called(1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'measurement forms validate ranges and support create edit delete',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const defs = <String, dynamic>{
        'data': [
          {
            'code': 'waist',
            'name': 'Waist',
            'min': 30,
            'max': 200,
            'unit': 'cm',
            'required': true,
          },
        ],
      };
      const profile = <String, dynamic>{
        'uuid': 'profile-id',
        'name': 'QA',
        'garment_type': 'perahan_tunban',
        'display_unit': 'cm',
        'measurements': {'waist': 80},
      };
      when(
        () => repo.measurementDefinitions('perahan_tunban'),
      ).thenAnswer((_) async => defs);
      when(() => repo.measurements()).thenAnswer(
        (_) async => {
          'data': [profile],
        },
      );
      when(() => repo.createMeasurement(any())).thenAnswer((_) async => saved);
      when(
        () => repo.updateMeasurement('profile-id', any()),
      ).thenAnswer((_) async => saved);
      when(
        () => repo.deleteMeasurement('profile-id'),
      ).thenAnswer((_) async => saved);
      await tester.pumpWidget(app(repo, const MeasurementsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New profile'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'QA profile');
      await tester.enterText(fields.at(1), '10');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a valid measurement within the range.'),
        findsOneWidget,
      );
      verifyNever(() => repo.createMeasurement(any()));
      await tester.enterText(fields.at(1), '85');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      verify(() => repo.createMeasurement(any())).called(1);
      await tester.tap(find.byTooltip('Edit profile'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(1), '90');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      verify(() => repo.updateMeasurement('profile-id', any())).called(1);
      await tester.tap(find.byTooltip('Delete profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      verify(() => repo.deleteMeasurement('profile-id')).called(1);
      expect(tester.takeException(), isNull);
    },
  );
}
