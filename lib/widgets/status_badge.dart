import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color? color;

  const StatusBadge({
    super.key,
    required this.label,
    this.color,
  });

  Color _resolveColor() {
    if (color != null) return color!;
    final lower = label.toLowerCase();
    if (lower.contains('active') ||
        lower.contains('present') ||
        lower.contains('approved') ||
        lower.contains('completed') ||
        lower.contains('delivered') ||
        lower.contains('confirmed') ||
        lower.contains('visited') ||
        lower.contains('in stock')) {
      return NexColors.success;
    }
    if (lower.contains('pending') ||
        lower.contains('submitted') ||
        lower.contains('draft') ||
        lower.contains('processing') ||
        lower.contains('late') ||
        lower.contains('low')) {
      return NexColors.warning;
    }
    if (lower.contains('absent') ||
        lower.contains('cancel') ||
        lower.contains('reject') ||
        lower.contains('out of stock') ||
        lower.contains('inactive')) {
      return NexColors.danger;
    }
    return NexColors.info;
  }

  @override
  Widget build(BuildContext context) {
    final c = _resolveColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: c,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
