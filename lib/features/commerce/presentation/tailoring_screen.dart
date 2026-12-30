import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../application/commerce_controller.dart';
import '../application/measurement_controller.dart';
import 'commerce_ui.dart';

class TailoringScreen extends ConsumerWidget {
  const TailoringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context);
    final requests = ref.watch(tailoringProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.text('tailoring')),
        actions: [
          IconButton(
            tooltip: s.text('newTailoring'),
            onPressed: () => context.push('/tailoring/new'),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: requests.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(errorMessage(e, s))),
        data: (response) {
          final items = rowsData(response);
          return items.isEmpty
              ? Center(child: Text(s.text('noTailoring')))
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final row = items[i];
                    final uuid = row['uuid']?.toString() ?? '';
                    final product = row['product'];
                    return ListTile(
                      title: Text(
                        product is Map
                            ? product['name']?.toString() ?? uuid
                            : uuid,
                      ),
                      subtitle: Text(row['status']?.toString() ?? ''),
                      onTap: uuid.isEmpty
                          ? null
                          : () => context.push('/tailoring/$uuid'),
                    );
                  },
                );
        },
      ),
    );
  }
}

class TailoringDetailScreen extends ConsumerWidget {
  const TailoringDetailScreen({required this.uuid, super.key});
  final String uuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.text('tailoring'))),
      body: ref
          .watch(tailoringDetailsProvider(uuid))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(errorMessage(e, s))),
            data: (response) {
              final row = objectData(response);
              final product = row['product'];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    title: Text(
                      product is Map
                          ? product['name']?.toString() ?? uuid
                          : uuid,
                    ),
                    subtitle: Text(row['status']?.toString() ?? ''),
                  ),
                  Text(row['notes']?.toString() ?? ''),
                  ...rowsData(row['measurements']).map(
                    (m) => ListTile(
                      title: Text('${m['name'] ?? m['code'] ?? ''}'),
                      trailing: Text(
                        '${m['display_value'] ?? m['value_cm'] ?? ''} ${m['display_unit'] ?? 'cm'}',
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
    );
  }
}

class TailoringCreateScreen extends ConsumerStatefulWidget {
  const TailoringCreateScreen({super.key});
  @override
  ConsumerState<TailoringCreateScreen> createState() => _TailoringCreateState();
}

class _TailoringCreateState extends ConsumerState<TailoringCreateScreen> {
  final _form = GlobalKey<FormState>();
  final product = TextEditingController();
  final variant = TextEditingController();
  final notes = TextEditingController();
  String? _profile;
  bool _busy = false;

  @override
  void dispose() {
    product.dispose();
    variant.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(commerceRepositoryProvider).tailoringRequest({
        'product_slug': product.text.trim(),
        'measurement_profile_uuid': _profile,
        if (variant.text.trim().isNotEmpty) 'variant_sku': variant.text.trim(),
        if (notes.text.trim().isNotEmpty) 'notes': notes.text.trim(),
      });
      if (!mounted) return;
      ref.invalidate(tailoringProvider);
      ref.invalidate(cartProvider);
      context.pop();
    } catch (error) {
      if (mounted) showRequestError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final profiles = ref.watch(measurementProfilesProvider);
    final rows = rowsData(profiles.value ?? {});
    final valid = rows.any((row) => row['uuid'] == _profile);
    return Scaffold(
      appBar: AppBar(title: Text(s.text('newTailoring'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: product,
              decoration: InputDecoration(labelText: s.text('productSlug')),
              validator: (v) => requiredText(v, s),
            ),
            TextFormField(
              controller: variant,
              decoration: InputDecoration(labelText: s.text('variant')),
            ),
            profiles.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text(errorMessage(e, s)),
              data: (_) => DropdownButtonFormField<String>(
                initialValue: valid ? _profile : null,
                decoration: InputDecoration(labelText: s.text('savedProfiles')),
                isExpanded: true,
                items: rows
                    .where((r) => r['uuid'] is String)
                    .map(
                      (r) => DropdownMenuItem<String>(
                        value: r['uuid'] as String,
                        child: Text(r['name']?.toString() ?? ''),
                      ),
                    )
                    .toList(),
                onChanged: _busy ? null : (v) => setState(() => _profile = v),
                validator: (v) => requiredText(v, s),
              ),
            ),
            TextFormField(
              controller: notes,
              maxLines: 4,
              maxLength: 1000,
              decoration: InputDecoration(labelText: s.text('notes')),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy || rows.isEmpty ? null : _submit,
              child: Text(s.text('addToCart')),
            ),
          ],
        ),
      ),
    );
  }
}
