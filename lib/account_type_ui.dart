import 'package:flutter/material.dart';

String typeEmoji(String type) {
  switch (type) {
    case 'mizaru':
      return '🙈';
    case 'iwazaru':
      return '🙊';
    case 'kikazaru':
      return '🙉';
    default:
      return '';
  }
}

String typeLabel(String type) {
  switch (type) {
    case 'mizaru':
      return '見ざる';
    case 'iwazaru':
      return '言わざる';
    case 'kikazaru':
      return '聞かざる';
    default:
      return '';
  }
}

void showTypeChangedDialog(BuildContext context, String type) {
  showDialog(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFF17394A), width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'アカウントが\n切り替わりました',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 12),
            Text(typeEmoji(type), style: const TextStyle(fontSize: 64)),
            const SizedBox(height: 4),
            Text(typeLabel(type), style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    ),
  );
}