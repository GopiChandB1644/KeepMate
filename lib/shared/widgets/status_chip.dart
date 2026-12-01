import 'package:flutter/material.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/enums/item_enums.dart';

class StatusChip extends StatelessWidget {
  final ItemStatus status;
  final String? customLabel;

  const StatusChip({
    super.key,
    required this.status,
    this.customLabel,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    final isDark = context.isDark;

    switch (status) {
      case ItemStatus.active:
        bg = isDark
            ? const Color(0xFF14532D).withValues(alpha: 0.35)
            : const Color(0xFFDCFCE7);
        fg = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
        break;
      case ItemStatus.upcoming:
        bg = isDark
            ? const Color(0xFF78350F).withValues(alpha: 0.35)
            : const Color(0xFFFEF3C7);
        fg = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
        break;
      case ItemStatus.dueToday:
      case ItemStatus.expired:
        bg = isDark
            ? const Color(0xFF7F1D1D).withValues(alpha: 0.35)
            : const Color(0xFFFEE2E2);
        fg = isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C);
        break;
      case ItemStatus.completed:
        bg = isDark
            ? const Color(0xFF0C4A6E).withValues(alpha: 0.35)
            : const Color(0xFFE0F2FE);
        fg = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
        break;
      case ItemStatus.consumed:
      case ItemStatus.discarded:
      case ItemStatus.archived:
        bg = isDark
            ? const Color(0xFF334155).withValues(alpha: 0.35)
            : const Color(0xFFF1F5F9);
        fg = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              customLabel ?? status.localizedLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
