import 'package:flutter/material.dart';
import 'glass_container.dart';
import '../theme/app_theme.dart';

class LiquidConfirmationDialog extends StatelessWidget {
  final String title;
  final String content;
  final String confirmText;
  final String cancelText;
  final VoidCallback onConfirm;
  final Color confirmColor;
  final bool isDestructive;

  const LiquidConfirmationDialog({
    super.key,
    required this.title,
    required this.content,
    required this.onConfirm,
    this.confirmText = 'Confirm',
    this.cancelText = 'Cancel',
    this.confirmColor = AppTheme.primaryOrange,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    // Determine effective confirm color based on destructive flag
    final effectiveConfirmColor = isDestructive ? AppTheme.errorRed : confirmColor;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: GlassContainer(
        borderRadius: BorderRadius.circular(28),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title, 
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              )
            ),
            const SizedBox(height: 16),
            Text(
              content,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false), // Return false on cancel
                  child: Text(
                    cancelText, 
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context, true); // Return true on confirm
                    onConfirm();
                  },
                  child: Text(
                    confirmText, 
                    style: TextStyle(color: effectiveConfirmColor, fontWeight: FontWeight.bold)
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  // Helper to show the dialog and await result (true/false)
  static Future<bool> show(BuildContext context, {
    required String title,
    required String content,
    required VoidCallback onConfirm,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => LiquidConfirmationDialog(
        title: title,
        content: content,
        onConfirm: onConfirm,
        confirmText: confirmText,
        cancelText: cancelText,
        isDestructive: isDestructive,
      ),
    );
    return result ?? false;
  }
}
