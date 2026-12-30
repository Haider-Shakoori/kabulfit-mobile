import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../application/commerce_controller.dart';
import 'commerce_ui.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _coupon = TextEditingController();
  String? _address;
  String? _method;
  String? _requestId;
  String? _fingerprint;
  bool _busy = false;
  bool _completed = false;
  String? _error;

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _completed || !_form.currentState!.validate()) return;
    final s = AppLocalizations.of(context);
    final coupon = _coupon.text.trim();
    final fingerprint = '$_address|$_method|$coupon';
    if (_fingerprint != fingerprint) {
      _fingerprint = fingerprint;
      _requestId = const Uuid().v4();
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final response = objectData(
        await ref.read(commerceRepositoryProvider).checkout({
          'address_uuid': _address,
          'shipping_method': _method,
          'request_id': _requestId,
          if (coupon.isNotEmpty) 'coupon': coupon,
        }),
      );
      final uuid = response['order_uuid'];
      if (!mounted) return;
      setState(() => _completed = true);
      ref.invalidate(cartProvider);
      ref.invalidate(ordersProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${s.text('orderCreated')}: ${response['order_number'] ?? ''}',
          ),
        ),
      );
      // Creation does not imply payment or fulfillment.
      if (uuid is String && uuid.isNotEmpty) {
        context.go('/orders/$uuid');
      } else {
        context.go('/orders');
      }
    } catch (error) {
      if (mounted) setState(() => _error = errorMessage(error, s));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final addresses = ref.watch(addressesProvider);
    final methods = ref.watch(shippingMethodsProvider);
    final addressRows = rowsData(addresses.value ?? {});
    final methodRows = rowsData(methods.value ?? {});
    final validAddress = addressRows.any((row) => row['uuid'] == _address);
    final validMethod = methodRows.any((row) => row['code'] == _method);
    return Scaffold(
      appBar: AppBar(title: Text(s.text('checkout'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            addresses.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text(errorMessage(e, s)),
              data: (_) => DropdownButtonFormField<String>(
                key: ValueKey('address:${validAddress ? _address : ''}'),
                initialValue: validAddress ? _address : null,
                decoration: InputDecoration(labelText: s.text('addresses')),
                isExpanded: true,
                items: addressRows
                    .where((r) => r['uuid'] is String)
                    .map(
                      (r) => DropdownMenuItem<String>(
                        value: r['uuid'] as String,
                        child: Text(
                          '${r['label'] ?? r['recipient_name'] ?? r['city'] ?? r['uuid']}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _address = value),
                validator: (v) => requiredText(v, s),
              ),
            ),
            if (addressRows.isEmpty)
              TextButton(
                onPressed: _busy ? null : () => context.push('/account'),
                child: Text(s.text('addAddress')),
              ),
            const SizedBox(height: 16),
            methods.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text(errorMessage(e, s)),
              data: (_) => DropdownButtonFormField<String>(
                key: ValueKey('shipping:${validMethod ? _method : ''}'),
                initialValue: validMethod ? _method : null,
                decoration: InputDecoration(
                  labelText: s.text('shippingMethod'),
                ),
                isExpanded: true,
                items: methodRows
                    .where((r) => r['code'] is String)
                    .map(
                      (r) => DropdownMenuItem<String>(
                        value: r['code'] as String,
                        child: Text('${r['name'] ?? r['code']}'),
                      ),
                    )
                    .toList(),
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _method = value),
                validator: (v) => requiredText(v, s),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _coupon,
              enabled: !_busy,
              decoration: InputDecoration(labelText: s.text('coupon')),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed:
                  _busy ||
                      _completed ||
                      addressRows.isEmpty ||
                      methodRows.isEmpty
                  ? null
                  : _submit,
              child: Text(s.text('placeOrder')),
            ),
          ],
        ),
      ),
    );
  }
}
