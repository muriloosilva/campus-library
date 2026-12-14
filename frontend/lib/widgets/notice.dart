import 'package:flutter/material.dart';

// Green for success, red for failure. The app-wide ScaffoldMessenger keeps the
// notice on screen even after the screen that raised it closes.
void showNotice(BuildContext context, String text, {bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: error ? Colors.red : Colors.green,
    ),
  );
}
