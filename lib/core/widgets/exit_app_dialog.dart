import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

bool _isExitDialogOpen = false;

/// Shows a clean confirmation dialog before exiting the app on Android hardware back.
Future<void> showExitAppDialog(BuildContext context) async {
  if (_isExitDialogOpen || !context.mounted) return;
  _isExitDialogOpen = true;
  try {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Exit Universtree?'),
        content: const Text('Are you sure you want to close the app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Stay'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  } finally {
    _isExitDialogOpen = false;
  }
}
