import 'package:flutter/material.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/network/api_exception.dart';

Map<String, dynamic> objectData(Map<String, dynamic> response) =>
    response['data'] is Map
    ? Map<String, dynamic>.from(response['data'] as Map)
    : response;

List<Map<String, dynamic>> rowsData(Object? value) {
  final rows = value is Map ? value['data'] : value;
  return rows is List
      ? rows
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList()
      : [];
}

String errorMessage(Object error, AppLocalizations strings) {
  if (error is ApiException) {
    return [
      error.message,
      ...?error.validationErrors?.values.expand((messages) => messages),
    ].join('\n');
  }
  return strings.text('requestFailed');
}

void showRequestError(BuildContext context, Object error) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(errorMessage(error, AppLocalizations.of(context)))),
  );
}

String? requiredText(String? value, AppLocalizations strings) =>
    value == null || value.trim().isEmpty ? strings.text('required') : null;

Future<bool> confirmDelete(
  BuildContext context,
  String title,
  String message,
) async {
  final s = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(s.text('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(s.text('delete')),
            ),
          ],
        ),
      ) ??
      false;
}

Future<bool?> showSaveDialog(BuildContext context, SaveDialog dialog) async {
  final route = DialogRoute<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => dialog,
  );
  final result = await Navigator.of(context).push(route);
  await route.completed;
  return result;
}

/// A form owns its controllers until it is removed from the widget tree.
/// Disable repeat submissions and show server-side validation in the dialog.
class SaveDialog extends StatefulWidget {
  const SaveDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.save,
  });
  final String title;
  final List<Widget> fields;
  final Future<void> Function() save;

  @override
  State<SaveDialog> createState() => _SaveDialogState();
}

class _SaveDialogState extends State<SaveDialog> {
  final _form = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.save();
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = errorMessage(error, AppLocalizations.of(context));
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: 420,
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ...widget.fields,
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context, false),
            child: Text(s.text('cancel')),
          ),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(s.text('save')),
          ),
        ],
      ),
    );
  }
}
