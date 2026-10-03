import 'package:flutter/material.dart';

Future<void> showHomeUnavailable(
  BuildContext context,
  String feature,
) => showDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: const Text('Ainda não implementado'),
    content: Text(
      '$feature: esta funcionalidade ainda não foi implementada. Por enquanto, você pode consultar seus resumos na Home.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(dialogContext).pop(),
        child: const Text('Entendi'),
      ),
    ],
  ),
);
