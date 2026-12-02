import 'dart:ui';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/enums/item_enums.dart';
import '../../core/localization/app_strings.dart';
import '../../features/settings/cubit/settings_cubit.dart';

class MainShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final ValueNotifier<ItemCategory> _homeCategoryNotifier =
      ValueNotifier<ItemCategory>(ItemCategory.lifePocket);

  @override
  void dispose() {
    _homeCategoryNotifier.dispose();
    super.dispose();
  }

  LinearGradient _activeBackgroundGradient(
    BuildContext context,
    int branchIndex,
    ItemCategory category,
  ) {
    switch (branchIndex) {
      case 0:
        return AppColors.scaffoldGradientForCategory(context, category);
      case 1:
        return AppColors.vaultScaffoldGradient(context);
      default:
        return AppColors.scaffoldGradient(context);
    }
  }

  List<Color> _activeCapsuleColors(int branchIndex, ItemCategory category) {
    switch (branchIndex) {
      case 0:
        return AppColors.categoryCapsuleColors(category);
      case 1:
        return const [
          AppColors.vaultColor,
          Color(0xFF9333EA),
          Color(0xFF6366F1),
        ];
      default:
        return const [
          Color(0xFF3B82F6),
          AppColors.primary,
          AppColors.secondary,
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    // Subscribe to EasyLocalization locale changes across GoRouter shell branches.
    EasyLocalization.of(context)?.locale;
    final isDark = context.isDark;
    final branchIndex = widget.navigationShell.currentIndex.clamp(0, 2);

    return PopScope(
      key: const ValueKey('main_shell_pop_scope'),
      canPop: widget.navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (widget.navigationShell.currentIndex != 0) {
          widget.navigationShell.goBranch(0);
        }
      },
      child: CategoryGradientScope(
        notifier: _homeCategoryNotifier,
        child: ValueListenableBuilder<ItemCategory>(
          valueListenable: _homeCategoryNotifier,
          builder: (context, activeCategory, _) {
            final capsuleColors =
                _activeCapsuleColors(branchIndex, activeCategory);
            final activeGlowColor = capsuleColors.first;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: _activeBackgroundGradient(
                  context,
                  branchIndex,
                  activeCategory,
                ),
              ),
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: widget.navigationShell,
                bottomNavigationBar: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: Container(
                      height: 66,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: (isDark ? Colors.black : activeGlowColor)
                                .withValues(alpha: isDark ? 0.42 : 0.12),
                            blurRadius: 24,
                            spreadRadius: 0,
                            offset: const Offset(0, 8),
                          ),
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.24 : 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                      .withValues(alpha: 0.88)
                                  : Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.14)
                                    : Colors.white.withValues(alpha: 0.95),
                                width: 1.4,
                              ),
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final slotWidth = constraints.maxWidth / 3;

                                return Stack(
                                  children: [
                                    // Luminous floating active capsule matching category
                                    AnimatedPositioned(
                                      duration:
                                          const Duration(milliseconds: 280),
                                      curve: Curves.easeOutCubic,
                                      left: branchIndex * slotWidth,
                                      top: 0,
                                      bottom: 0,
                                      width: slotWidth,
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 280),
                                        curve: Curves.easeOutCubic,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: capsuleColors,
                                          ),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.40),
                                            width: 1.1,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: activeGlowColor
                                                  .withValues(alpha: 0.36),
                                              blurRadius: 14,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        _navItem(
                                          context: context,
                                          index: 0,
                                          label: AppStrings.navHome.trSafe(),
                                          icon: Icons.home_outlined,
                                          activeIcon: Icons.home_rounded,
                                        ),
                                        _navItem(
                                          context: context,
                                          index: 1,
                                          label: AppStrings.navVault.trSafe(),
                                          icon: Icons.folder_shared_outlined,
                                          activeIcon:
                                              Icons.folder_shared_rounded,
                                        ),
                                        _navItem(
                                          context: context,
                                          index: 2,
                                          label:
                                              AppStrings.navSettings.trSafe(),
                                          icon: Icons.settings_outlined,
                                          activeIcon: Icons.settings_rounded,
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _navItem({
    required BuildContext context,
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
  }) {
    final isSelected = widget.navigationShell.currentIndex == index;
    final color = isSelected ? Colors.white : context.textSecondaryColor;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (index == 2) {
              try {
                context.read<SettingsCubit>().refreshStorageStats();
              } catch (_) {}
            }
            widget.navigationShell.goBranch(
              index,
              initialLocation: index == widget.navigationShell.currentIndex,
            );
          },
          borderRadius: BorderRadius.circular(999),
          splashColor: AppColors.primary.withValues(alpha: 0.14),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.12 : 1.0,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutBack,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      isSelected ? activeIcon : icon,
                      key: ValueKey('${index}_$isSelected'),
                      color: color,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
