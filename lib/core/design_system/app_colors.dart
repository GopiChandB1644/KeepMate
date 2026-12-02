import 'package:flutter/material.dart';
import '../enums/item_enums.dart';

class AppColors {
  AppColors._();

  /// Reactive theme flag synchronized with active ThemeMode and system brightness
  static bool isDark = false;

  /// Helper to select between light and dark palette tokens
  static Color _p(Color light, Color dark) => isDark ? dark : light;

  static bool computeIsDark(ThemeMode mode, [Brightness? platformBrightness]) {
    Brightness? platform = platformBrightness;
    if (platform == null) {
      try {
        platform =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
      } catch (_) {
        platform = Brightness.light;
      }
    }
    return switch (mode) {
      ThemeMode.light => false,
      ThemeMode.dark => true,
      ThemeMode.system => platform == Brightness.dark,
    };
  }

  static void updateTheme(ThemeMode mode, [Brightness? platformBrightness]) {
    isDark = computeIsDark(mode, platformBrightness);
  }

  // Brand primary colors (Modern Indigo & Emerald) - Strictly Preserved
  static const Color primary = Color(0xFF2563EB); // Vibrant Blue
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color secondary = Color(0xFF0D9488); // Teal
  static const Color accent = Color(0xFFF59E0B); // Amber

  // Functional Semantic Colors
  static const Color safeGreen = Color(0xFF16A34A); // Safe, active, paid
  static const Color warningOrange = Color(0xFFEA580C); // Approaching expiry
  static const Color dangerRed = Color(0xFFDC2626); // Expired, due today, error
  static const Color infoBlue = Color(0xFF0284C7); // Information, synced

  // Module category colors
  static const Color lifePocketColor = Color(0xFF4F46E5); // Indigo
  static const Color callAlertColor = Color(0xFF059669); // Emerald
  static const Color freshCheckColor = callAlertColor; // Legacy alias
  static const Color docAlertColor = Color(0xFFD97706); // Amber/Bronze
  static const Color medicineCareColor = Color(0xFFE11D48); // Rose / Crimson
  static const Color vaultColor = Color(0xFF7C3AED); // Violet

  // Surfaces & Backgrounds
  static Color get background =>
      _p(const Color(0xFFF8FAFC), const Color(0xFF0F172A));
  static Color get surface =>
      _p(const Color(0xFFFFFFFF), const Color(0xFF1E293B));
  static Color get surfaceRaised =>
      _p(const Color(0xFFF1F5F9), const Color(0xFF334155));
  static Color get surfaceSubtle =>
      _p(const Color(0xFFF8FAFC), const Color(0xFF162032));
  static Color get cardBorder =>
      _p(const Color(0xFFE2E8F0), const Color(0xFF334155));
  static Color get cardBorderSubtle =>
      _p(const Color(0xFFEEF2F6), const Color(0xFF263345));

  // Subtle semantic surface tints (Calm, non-aggressive backgrounds)
  static Color get primarySubtle => _p(
        const Color(0xFFEFF6FF),
        const Color(0xFF1E3A8A).withValues(alpha: 0.3),
      );
  static Color get safeGreenSubtle => _p(
        const Color(0xFFECFDF5),
        const Color(0xFF064E3B).withValues(alpha: 0.3),
      );
  static Color get warningOrangeSubtle => _p(
        const Color(0xFFFFFBEB),
        const Color(0xFF78350F).withValues(alpha: 0.3),
      );
  static Color get dangerRedSubtle => _p(
        const Color(0xFFFEF2F2),
        const Color(0xFF7F1D1D).withValues(alpha: 0.3),
      );

  // Text Colors
  static Color get textPrimary =>
      _p(const Color(0xFF0F172A), const Color(0xFFF8FAFC));
  static Color get textSecondary =>
      _p(const Color(0xFF475569), const Color(0xFF94A3B8));
  static Color get textMuted =>
      _p(const Color(0xFF94A3B8), const Color(0xFF64748B));

  // Shimmer / Divider
  static Color get divider =>
      _p(const Color(0xFFE2E8F0), const Color(0xFF1E293B));

  // --- Context-Aware Resolution Helpers ---
  static bool isDarkMode(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color surfaceOf(BuildContext context) =>
      isDarkMode(context) ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF);

  static Color surfaceRaisedOf(BuildContext context) =>
      isDarkMode(context) ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

  static Color surfaceSubtleOf(BuildContext context) =>
      isDarkMode(context) ? const Color(0xFF162032) : const Color(0xFFF8FAFC);

  static Color cardBorderOf(BuildContext context) =>
      isDarkMode(context) ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

  static Color cardBorderSubtleOf(BuildContext context) =>
      isDarkMode(context) ? const Color(0xFF263345) : const Color(0xFFEEF2F6);

  static Color textPrimaryOf(BuildContext context) =>
      isDarkMode(context) ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);

  static Color textSecondaryOf(BuildContext context) =>
      isDarkMode(context) ? const Color(0xFF94A3B8) : const Color(0xFF475569);

  static Color textMutedOf(BuildContext context) =>
      isDarkMode(context) ? const Color(0xFF64748B) : const Color(0xFF94A3B8);

  static Color dividerOf(BuildContext context) =>
      isDarkMode(context) ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);

  static Color primarySubtleOf(BuildContext context) => isDarkMode(context)
      ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
      : const Color(0xFFEFF6FF);

  static Color warningOrangeSubtleOf(BuildContext context) =>
      isDarkMode(context)
          ? const Color(0xFF78350F).withValues(alpha: 0.3)
          : const Color(0xFFFFFBEB);

  /// Primary brand color associated with each [ItemCategory].
  static Color categoryColor(ItemCategory category) {
    switch (category) {
      case ItemCategory.lifePocket:
        return lifePocketColor;
      case ItemCategory.callAlert:
        return callAlertColor;
      case ItemCategory.docAlert:
        return docAlertColor;
      case ItemCategory.medicineCare:
        return medicineCareColor;
    }
  }

  /// Soft gradient pair used for the active dock capsule & highlight accents.
  static List<Color> categoryCapsuleColors(ItemCategory category) {
    switch (category) {
      case ItemCategory.lifePocket:
        return const [Color(0xFF4F46E5), Color(0xFF2563EB), Color(0xFF0D9488)];
      case ItemCategory.callAlert:
        return const [Color(0xFF059669), Color(0xFF10B981), Color(0xFF0D9488)];
      case ItemCategory.docAlert:
        return const [Color(0xFFD97706), Color(0xFFF59E0B), Color(0xFFEA580C)];
      case ItemCategory.medicineCare:
        return const [Color(0xFFE11D48), Color(0xFFF43F5E), Color(0xFFDB2777)];
    }
  }

  /// Seamless atmospheric diagonal scaffold linear gradient matching
  /// KeepRemind's royal-blue to emerald-teal palette across light and dark themes.
  static LinearGradient scaffoldGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: [0.0, 0.36, 0.72, 1.0],
        colors: [
          Color(0xFF172554), // Deep royal indigo atmospheric glow
          Color(0xFF0F172A), // Rich midnight slate core
          Color(0xFF0D1B2E), // Deep oceanic navy transition
          Color(0xFF0B2933), // Subtle deep emerald-teal bottom wash
        ],
      );
    } else {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: [0.0, 0.36, 0.72, 1.0],
        colors: [
          Color(0xFFDFECFF), // Luminous periwinkle-blue mist
          Color(0xFFF3F8FF), // Airy cloud porcelain midpoint
          Color(0xFFEAF8F6), // Fresh mint-aqua veil
          Color(0xFFD5F1EE), // Serene teal horizon wash
        ],
      );
    }
  }

  /// Atmospheric diagonal gradient tailored to an active [ItemCategory].
  static LinearGradient scaffoldGradientForCategory(
    BuildContext context,
    ItemCategory? category,
  ) {
    if (category == null) return scaffoldGradient(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (category) {
      case ItemCategory.lifePocket:
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.36, 0.72, 1.0],
          colors: isDark
              ? const [
                  Color(0xFF1E1B4B), // Deep royal indigo
                  Color(0xFF0F172A),
                  Color(0xFF131B36),
                  Color(0xFF172554),
                ]
              : const [
                  Color(0xFFE0E7FF), // Crisp indigo mist
                  Color(0xFFF3F6FF),
                  Color(0xFFEEF2FF),
                  Color(0xFFDCE6FF),
                ],
        );
      case ItemCategory.callAlert:
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.36, 0.72, 1.0],
          colors: isDark
              ? const [
                  Color(0xFF064E3B), // Deep botanical emerald
                  Color(0xFF0F172A),
                  Color(0xFF0B2222),
                  Color(0xFF0F2E28),
                ]
              : const [
                  Color(0xFFD1FAE5), // Fresh mint mist
                  Color(0xFFF0FDF8),
                  Color(0xFFEBFDF6),
                  Color(0xFFCCFBF1),
                ],
        );
      case ItemCategory.docAlert:
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.36, 0.72, 1.0],
          colors: isDark
              ? const [
                  Color(0xFF451A03), // Deep warm amber-slate
                  Color(0xFF0F172A),
                  Color(0xFF1E1915),
                  Color(0xFF2C1D11),
                ]
              : const [
                  Color(0xFFFEF3C7), // Warm sunlit amber mist
                  Color(0xFFFFFDF5),
                  Color(0xFFFFFBEB),
                  Color(0xFFFDE8C8),
                ],
        );
      case ItemCategory.medicineCare:
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.36, 0.72, 1.0],
          colors: isDark
              ? const [
                  Color(0xFF4C0519), // Deep rose-slate
                  Color(0xFF0F172A),
                  Color(0xFF1F1221),
                  Color(0xFF311022),
                ]
              : const [
                  Color(0xFFFFE4E6), // Soft rose blush mist
                  Color(0xFFFFF6F7),
                  Color(0xFFFFF1F3),
                  Color(0xFFFCE7F3),
                ],
        );
    }
  }

  /// Atmospheric diagonal gradient for Document Vault screens.
  static LinearGradient vaultScaffoldGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: const [0.0, 0.36, 0.72, 1.0],
      colors: isDark
          ? const [
              Color(0xFF2E1065), // Deep twilight violet
              Color(0xFF0F172A),
              Color(0xFF1A1433),
              Color(0xFF231542),
            ]
          : const [
              Color(0xFFEDE9FE), // Airy lavender mist
              Color(0xFFF9F7FF),
              Color(0xFFF5F3FF),
              Color(0xFFE4DCFE),
            ],
    );
  }
}

/// Coordinates the active home category so outer shells like [MainShell] can
/// smoothly morph the full-screen background gradient across categories.
class CategoryGradientScope extends InheritedNotifier<ValueNotifier<ItemCategory>> {
  const CategoryGradientScope({
    super.key,
    required ValueNotifier<ItemCategory> super.notifier,
    required super.child,
  });

  static ValueNotifier<ItemCategory>? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<CategoryGradientScope>()
        ?.notifier;
  }

  /// Reads the notifier without registering a rebuild dependency (safe in callbacks).
  static ValueNotifier<ItemCategory>? read(BuildContext context) {
    return context
        .getInheritedWidgetOfExactType<CategoryGradientScope>()
        ?.notifier;
  }
}

/// Seamless BuildContext extension for robust, reactive theme color resolution
extension ThemeContextX on BuildContext {
  /// Whether the active Flutter Theme in this context is dark
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Full-screen ambient atmospheric background gradient
  LinearGradient get scaffoldGradient => AppColors.scaffoldGradient(this);

  /// Surface color for cards, panels, and modal backgrounds (White in Light, Slate-800 in Dark)
  Color get surfaceColor =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF);

  /// Slightly elevated / distinct surface for input boxes, date pickers, chips (Slate-100 in Light, Slate-700 in Dark)
  Color get surfaceRaisedColor =>
      isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

  /// Subtle container background
  Color get surfaceSubtleColor =>
      isDark ? const Color(0xFF162032) : const Color(0xFFF8FAFC);

  /// Standard card border color
  Color get cardBorderColor =>
      isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

  /// Subtle border color
  Color get cardBorderSubtleColor =>
      isDark ? const Color(0xFF263345) : const Color(0xFFEEF2F6);

  /// Primary high-contrast text color
  Color get textPrimaryColor =>
      isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);

  /// Secondary readable text color
  Color get textSecondaryColor =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

  /// Muted / disabled text color
  Color get textMutedColor =>
      isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);

  /// Divider color
  Color get dividerColor =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);

  /// Subtle tinted background for primary brand accents
  Color get primarySubtleColor => isDark
      ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
      : const Color(0xFFEFF6FF);

  /// Subtle tinted background for warning banners
  Color get warningSubtleColor => isDark
      ? const Color(0xFF78350F).withValues(alpha: 0.3)
      : const Color(0xFFFFFBEB);
}
