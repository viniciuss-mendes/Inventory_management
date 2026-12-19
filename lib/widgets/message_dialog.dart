import 'package:material_ui/material_ui.dart';

/// Shows a simple dialog with a title, an optional message and an Ok button.
///
/// Returns when the dialog is dismissed.
Future<void> showMessageDialog(
  BuildContext context, {
  required String title,
  String? message,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Ok'),
        ),
      ],
    ),
  );
}
