import 'package:flutter/material.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_text.dart';
import '../../core/enums/item_enums.dart';
import '../../features/tracked_items/domain/entities/tracked_item_entity.dart';
import 'status_chip.dart';

class ItemSummaryCard extends StatefulWidget {
  final TrackedItemEntity item;
  final VoidCallback onTap;
  final VoidCallback? onQuickAction;
  final String? quickActionLabel;

  const ItemSummaryCard({
    super.key,
    required this.item,
    required this.onTap,
    this.onQuickAction,
    this.quickActionLabel,
  });

  @override
  State<ItemSummaryCard> createState() => _ItemSummaryCardState();
}

class _ItemSummaryCardState extends State<ItemSummaryCard> {
  bool _isPressed = false;

  IconData get _icon {
    switch (widget.item.subcategory) {
      case ItemSubcategory.bill:
        return Icons.receipt_long_rounded;
      case ItemSubcategory.warranty:
        return Icons.verified_user_rounded;
      case ItemSubcategory.insurance:
        return Icons.health_and_safety_rounded;
      case ItemSubcategory.subscription:
        return Icons.subscriptions_rounded;
      case ItemSubcategory.purchase:
        return Icons.shopping_bag_rounded;
      case ItemSubcategory.grocery:
        return Icons.apple_rounded;
      case ItemSubcategory.document:
        return Icons.badge_rounded;
    }
  }

  Color get _iconColor {
    switch (widget.item.category) {
      case ItemCategory.lifePocket:
        return AppColors.lifePocketColor;
      case ItemCategory.freshCheck:
        return AppColors.freshCheckColor;
      case ItemCategory.docAlert:
        return AppColors.docAlertColor;
      case ItemCategory.medicineCare:
        return AppColors.medicineCareColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isUrgent =
        item.status == ItemStatus.expired || item.status == ItemStatus.dueToday;

    return AnimatedScale(
      scale: _isPressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isUrgent
                ? AppColors.dangerRed.withValues(alpha: 0.42)
                : context.cardBorderColor,
            width: isUrgent ? 1.3 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: (isUrgent ? AppColors.dangerRed : _iconColor)
                  .withValues(alpha: context.isDark ? 0.08 : 0.04),
              blurRadius: _isPressed ? 3 : 8,
              offset: Offset(0, _isPressed ? 1 : 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onHighlightChanged: (pressed) {
              if (_isPressed != pressed) {
                setState(() => _isPressed = pressed);
              }
            },
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _iconColor.withValues(alpha: 0.16),
                              _iconColor.withValues(alpha: 0.07),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(_icon, color: _iconColor, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: AppText.h3,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.subcategory.localizedName,
                              style: AppText.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: StatusChip(status: item.status),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(
                    height: 1,
                    color: context.cardBorderColor.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.event_rounded,
                              size: 15,
                              color: isUrgent
                                  ? AppColors.dangerRed
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                item.relativeTimeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isUrgent
                                      ? AppColors.dangerRed
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (widget.onQuickAction != null &&
                            widget.quickActionLabel != null)
                          TextButton.icon(
                            onPressed: widget.onQuickAction,
                            icon: const Icon(Icons.check_circle_outline_rounded,
                                size: 15),
                            label: Text(
                              widget.quickActionLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: isUrgent
                                  ? AppColors.dangerRed
                                  : AppColors.primary,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              textStyle: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
