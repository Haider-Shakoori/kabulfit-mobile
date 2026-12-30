import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../application/commerce_controller.dart';
import 'commerce_ui.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});
  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _busy = false;

  Future<void> _edit([Map<String, dynamic>? row]) async {
    final s = AppLocalizations.of(context);
    final fields = <String, TextEditingController>{
      for (final key in [
        'label',
        'recipient_name',
        'phone',
        'country_code',
        'city',
        'province',
        'address_line1',
        'address_line2',
        'postal_code',
      ])
        key: TextEditingController(
          text: row?[key]?.toString() ?? (key == 'country_code' ? 'AF' : ''),
        ),
    };
    const labels = {
      'label': 'addressLabel',
      'recipient_name': 'recipient',
      'phone': 'phone',
      'country_code': 'country',
      'city': 'city',
      'province': 'province',
      'address_line1': 'addressLine',
      'address_line2': 'addressLine2',
      'postal_code': 'postalCode',
    };
    const required = {
      'recipient_name',
      'phone',
      'country_code',
      'city',
      'address_line1',
    };
    final repository = ref.read(commerceRepositoryProvider);
    try {
      final saved = await showSaveDialog(
        context,
        SaveDialog(
          title: s.text(row == null ? 'addAddress' : 'editAddress'),
          fields: fields.entries
              .map(
                (entry) => TextFormField(
                  controller: entry.value,
                  decoration: InputDecoration(
                    labelText: s.text(labels[entry.key]!),
                  ),
                  keyboardType: entry.key == 'phone'
                      ? TextInputType.phone
                      : TextInputType.text,
                  validator: (value) {
                    if (required.contains(entry.key)) {
                      final error = requiredText(value, s);
                      if (error != null) return error;
                    }
                    if (entry.key == 'country_code' &&
                        !RegExp(r'^[a-zA-Z]{2}$').hasMatch(value!.trim())) {
                      return s.text('invalidCountry');
                    }
                    return null;
                  },
                ),
              )
              .toList(),
          save: () async {
            final data = <String, dynamic>{
              for (final entry in fields.entries)
                entry.key: entry.key == 'country_code'
                    ? entry.value.text.trim().toUpperCase()
                    : entry.value.text.trim(),
              if (row?['is_default'] is bool) 'is_default': row!['is_default'],
            };
            if (row == null) {
              await repository.addAddress(data);
            } else {
              await repository.updateAddress(row['uuid'] as String, data);
            }
          },
        ),
      );
      if (mounted && saved == true) {
        ref.invalidate(addressesProvider);
        ref.invalidate(accountProvider);
      }
    } finally {
      for (final controller in fields.values) {
        controller.dispose();
      }
    }
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final s = AppLocalizations.of(context);
    if (_busy ||
        !await confirmDelete(
          context,
          s.text('deleteAddress'),
          s.text('deleteAddressConfirm'),
        ) ||
        !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(commerceRepositoryProvider)
          .deleteAddress(row['uuid'] as String);
      if (mounted) {
        ref.invalidate(addressesProvider);
        ref.invalidate(accountProvider);
      }
    } catch (error) {
      if (mounted) showRequestError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final account = ref.watch(accountProvider);
    final addresses = ref.watch(addressesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.text('account'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          account.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(errorMessage(e, s)),
            data: (response) {
              final data = objectData(response);
              return Card(
                child: ListTile(
                  title: Text(data['name']?.toString() ?? ''),
                  subtitle: Text(data['email']?.toString() ?? ''),
                ),
              );
            },
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final entry in {
                'measurements': '/measurements',
                'wishlist': '/wishlist',
                'orders': '/orders',
                'tailoring': '/tailoring',
              }.entries)
                TextButton(
                  onPressed: () => context.push(entry.value),
                  child: Text(s.text(entry.key)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.text('addresses'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.icon(
                onPressed: _busy ? null : () => _edit(),
                icon: const Icon(Icons.add),
                label: Text(s.text('addAddress')),
              ),
            ],
          ),
          addresses.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Column(
              children: [
                Text(errorMessage(e, s)),
                TextButton(
                  onPressed: () => ref.invalidate(addressesProvider),
                  child: Text(s.text('retry')),
                ),
              ],
            ),
            data: (response) {
              final items = rowsData(response);
              if (items.isEmpty) return Text(s.text('noAddresses'));
              return Column(
                children: items
                    .map(
                      (row) => Card(
                        child: ListTile(
                          title: Text(
                            row['label']?.toString().isNotEmpty == true
                                ? row['label'].toString()
                                : row['recipient_name']?.toString() ?? '',
                          ),
                          subtitle: Text(
                            [
                                  row['address_line1'],
                                  row['city'],
                                  row['country_code'],
                                ]
                                .where(
                                  (v) => v != null && v.toString().isNotEmpty,
                                )
                                .join(', '),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: s.text('editAddress'),
                                onPressed: _busy || row['uuid'] is! String
                                    ? null
                                    : () => _edit(row),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: s.text('deleteAddress'),
                                onPressed: _busy || row['uuid'] is! String
                                    ? null
                                    : () => _delete(row),
                                icon: const Icon(Icons.delete_outline),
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
