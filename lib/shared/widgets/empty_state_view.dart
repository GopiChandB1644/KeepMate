import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_text.dart';

class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: 0.16),
                    AppColors.secondary.withValues(alpha: 0.06),
                    Colors.transparent,
                  ],
                  stops: const [0.45, 0.78, 1.0],
                ),
              ),
              alignment: Alignment.center,
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primary.withValues(alpha: 0.14),
                      AppColors.secondary.withValues(alpha: 0.10),
                    ],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.22),
                    width: 1.2,
                  ),
                ),
                child: Icon(icon, size: 30, color: AppColors.primary),
              ),
            )
                .animate()
                .fadeIn(duration: 240.ms)
                .scale(
                  begin: const Offset(0.84, 0.84),
                  end: const Offset(1.0, 1.0),
                  duration: 280.ms,
                  curve: Curves.easeOutBack,
                ),
            const SizedBox(height: 16),
            Text(
              title,
              style: AppText.h3.copyWith(fontSize: 18),
              textAlign: TextAlign.center,
            )
                .animate(delay: 60.ms)
                .fadeIn(duration: 220.ms)
                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                description,
                style: AppText.bodyMedium,
                textAlign: TextAlign.center,
              ),
            )
                .animate(delay: 110.ms)
                .fadeIn(duration: 220.ms)
                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: Icon(actionIcon ?? Icons.add_rounded, size: 18),
                label: Text(
                  actionLabel!,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(180, 48),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              )
                  .animate(delay: 150.ms)
                  .fadeIn(duration: 220.ms)
                  .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
            ],
          ],
        ),
      ),
    );
  }
}
