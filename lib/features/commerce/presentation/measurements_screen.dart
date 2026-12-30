import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/network/api_exception.dart';
import '../application/measurement_controller.dart';
import 'commerce_ui.dart';

class MeasurementsScreen extends ConsumerStatefulWidget {
  const MeasurementsScreen({super.key});
  @override
  ConsumerState<MeasurementsScreen> createState() => _MeasurementsScreenState();
}

class _MeasurementsScreenState extends ConsumerState<MeasurementsScreen> {
  String _garment = 'perahan_tunban';
  bool _busy = false;

  Future<void> _edit([Map<String, dynamic>? profile]) async {
    if (_busy) return;
    final garment = profile?['garment_type']?.toString() ?? _garment;
    final unit = profile?['display_unit'] == 'in' ? 'in' : 'cm';
    final repository = ref.read(commerceRepositoryProvider);
    final s = AppLocalizations.of(context);
    final name = TextEditingController(
      text: profile?['name']?.toString() ?? '',
    );
    final inputs = <String, TextEditingController>{};
    setState(() => _busy = true);
    try {
      final definitions = rowsData(
        await repository.measurementDefinitions(garment, unit: unit),
      );
      if (!mounted) return;
      if (definitions.isEmpty) throw StateError('No definitions');
      final existing = profile?['measurements'];
      final previous = <String, double>{};
      if (existing is Map) {
        // Cloudflare profiles store canonical centimetres, regardless of display unit.
        for (final e in existing.entries) {
          final cm = double.tryParse(e.value.toString());
          if (cm != null) {
            previous[e.key.toString()] = unit == 'in' ? cm / 2.54 : cm;
          }
        }
      } else if (existing is List) {
        for (final e in existing.whereType<Map>()) {
          final display = double.tryParse(
            (e['display_value'] ?? e['value'] ?? '').toString(),
          );
          final cm = double.tryParse((e['value_cm'] ?? '').toString());
          if (e['code'] is String) {
            final parsed =
                display ??
                (cm == null ? null : (unit == 'in' ? cm / 2.54 : cm));
            if (parsed != null) previous[e['code'] as String] = parsed;
          }
        }
      }
      for (final definition in definitions) {
        final code = definition['code'] as String;
        inputs[code] = TextEditingController(
          text: previous[code]?.toStringAsFixed(2) ?? '',
        );
      }
      final saved = await showSaveDialog(
        context,
        SaveDialog(
          title: s.text(profile == null ? 'newProfile' : 'editProfile'),
          fields: [
            TextFormField(
              controller: name,
              maxLength: 100,
              decoration: InputDecoration(labelText: s.text('profileName')),
              validator: (v) => requiredText(v, s),
            ),
            for (final definition in definitions)
              TextFormField(
                controller: inputs[definition['code']],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText:
                      '${definition['name'] ?? definition['code']} ($unit)${definition['required'] == true ? ' *' : ''}',
                  helperText:
                      '${definition['min'] ?? ''}–${definition['max'] ?? ''}',
                ),
                validator: (value) {
                  final raw = value?.trim() ?? '';
                  if (raw.isEmpty) {
                    return definition['required'] == true
                        ? s.text('required')
                        : null;
                  }
                  final n = double.tryParse(raw);
                  final min = double.tryParse('${definition['min']}');
                  final max = double.tryParse('${definition['max']}');
                  if (n == null ||
                      !n.isFinite ||
                      n <= 0 ||
                      (min != null && n < min) ||
                      (max != null && n > max)) {
                    return s.text('invalidMeasurement');
                  }
                  return null;
                },
              ),
          ],
          save: () async {
            final values = <String, double>{
              for (final entry in inputs.entries)
                if (entry.value.text.trim().isNotEmpty)
                  entry.key: double.parse(entry.value.text.trim()),
            };
            if (values.isEmpty) throw ApiException(s.text('required'));
            final data = <String, dynamic>{
              'name': name.text.trim(),
              'garment_type': garment,
              'display_unit': unit,
              'measurements': values,
              if (profile?['weight_kg'] != null)
                'weight_kg': profile!['weight_kg'],
              if (profile?['is_default'] is bool)
                'is_default': profile!['is_default'],
            };
            if (profile == null) {
              await repository.createMeasurement(data);
            } else {
              await repository.updateMeasurement(
                profile['uuid'] as String,
                data,
              );
            }
          },
        ),
      );
      if (mounted && saved == true) ref.invalidate(measurementProfilesProvider);
    } catch (error) {
      if (mounted) showRequestError(context, error);
    } finally {
      name.dispose();
      for (final c in inputs.values) {
        c.dispose();
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(String uuid) async {
    final s = AppLocalizations.of(context);
    if (_busy ||
        !await confirmDelete(
          context,
          s.text('deleteProfile'),
          s.text('deleteProfileConfirm'),
        ) ||
        !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(commerceRepositoryProvider).deleteMeasurement(uuid);
      if (mounted) ref.invalidate(measurementProfilesProvider);
    } catch (error) {
      if (mounted) showRequestError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final definitions = ref.watch(measurementDefinitionsProvider(_garment));
    final profiles = ref.watch(measurementProfilesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.text('measurements'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _garment,
            decoration: InputDecoration(labelText: s.text('garmentType')),
            items: const ['perahan_tunban', 'dress', 'waistcoat']
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(s.text(value)),
                  ),
                )
                .toList(),
            onChanged: _busy
                ? null
                : (value) => setState(() => _garment = value ?? _garment),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : () => _edit(),
            icon: const Icon(Icons.add),
            label: Text(s.text('newProfile')),
          ),
          Text(
            s.text('availableMeasurements'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          definitions.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(errorMessage(e, s)),
            data: (response) => Column(
              children: rowsData(response)
                  .map(
                    (row) => ListTile(
                      title: Text('${row['name'] ?? row['code'] ?? ''}'),
                      subtitle: Text(
                        '${row['min'] ?? ''}–${row['max'] ?? ''} ${row['unit'] ?? ''}',
                      ),
                      trailing: row['required'] == true
                          ? const Text('*')
                          : null,
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            s.text('savedProfiles'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          profiles.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Column(
              children: [
                Text(errorMessage(e, s)),
                TextButton(
                  onPressed: () => ref.invalidate(measurementProfilesProvider),
                  child: Text(s.text('retry')),
                ),
              ],
            ),
            data: (response) {
              final items = rowsData(response);
              return items.isEmpty
                  ? Text(s.text('noProfiles'))
                  : Column(
                      children: items
                          .map(
                            (row) => Card(
                              child: ListTile(
                                title: Text(row['name']?.toString() ?? ''),
                                subtitle: Text(
                                  s.text(row['garment_type']?.toString() ?? ''),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: s.text('editProfile'),
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: _busy || row['uuid'] is! String
                                          ? null
                                          : () => _edit(row),
                                    ),
                                    IconButton(
                                      tooltip: s.text('deleteProfile'),
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: _busy || row['uuid'] is! String
                                          ? null
                                          : () =>
                                                _delete(row['uuid'] as String),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
            },
          ),
        ],
      ),
    );
  }
}
