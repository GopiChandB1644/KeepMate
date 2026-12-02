import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_routes.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/enums/item_enums.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../shared/widgets/detail_components.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../medicine_care/cubit/medicine_cubit.dart';
import '../../medicine_care/cubit/medicine_state.dart';
import '../../medicine_care/domain/entities/dose_log_entity.dart';
import '../../medicine_care/domain/entities/medicine_entity.dart';
import '../../medicine_care/presentation/medicine_detail_page.dart';
import '../../call_alert/cubit/call_cubit.dart';
import '../../call_alert/cubit/call_state.dart';
import '../../call_alert/domain/entities/call_reminder_entity.dart';
import '../../call_alert/presentation/widgets/call_reminder_card.dart';
import '../../tracked_items/cubit/items_cubit.dart';
import '../../tracked_items/cubit/items_state.dart';
import '../../tracked_items/domain/entities/tracked_item_entity.dart';
import '../widgets/home_feature_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  ItemCategory _selectedCategory = ItemCategory.lifePocket;

  CallState? _safeCallState(BuildContext context) {
    try {
      return context.watch<CallCubit>().state;
    } catch (_) {
      return null;
    }
  }

  bool _isHomeActiveItem(TrackedItemEntity item) {
    return item.status != ItemStatus.completed &&
        item.status != ItemStatus.consumed &&
        item.status != ItemStatus.discarded &&
        item.status != ItemStatus.archived;
  }

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context)?.locale;
    final callState = _safeCallState(context);
    return BlocBuilder<ItemsCubit, ItemsState>(
      builder: (context, state) {
        return BlocBuilder<MedicineCubit, MedicineState>(
          builder: (context, medState) {
            final cubit = context.read<ItemsCubit>();
            final allCalls = callState is CallLoaded
                ? callState.calls
                : const <CallReminderEntity>[];
            final homeCalls =
                allCalls.where((c) => c.isActive && !c.isCompleted).toList();
            final allCategoryItems = state.items
                .where((e) => e.category == _selectedCategory)
                .toList();
            final tabItems =
                allCategoryItems.where(_isHomeActiveItem).toList();
            final urgentTabItems = tabItems
                .where((e) =>
                    e.status == ItemStatus.dueToday ||
                    e.status == ItemStatus.upcoming ||
                    e.status == ItemStatus.expired)
                .toList();

            final tabDueToday =
                tabItems.where((e) => e.status == ItemStatus.dueToday).length;
            final tabUpcoming =
                tabItems.where((e) => e.status == ItemStatus.upcoming).length;
            final tabActive =
                tabItems.where((e) => e.status == ItemStatus.active).length;

            final fabConfig = _getFabConfig();
            final hasShellScope = CategoryGradientScope.read(context) != null;

            final scaffold = Scaffold(
              backgroundColor: Colors.transparent,
              appBar: KeepRemindAppBar(
                leading: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: fabConfig.color.withValues(alpha: 0.24),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      width: 40,
                      height: 40,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
                title: AppStrings.appName,
                subtitle: AppStrings.appTagline.trSafe(),
                showBack: false,
                actions: [
                  CircleIconButton(
                    icon: Icons.search_rounded,
                    size: 38,
                    tooltip: AppStrings.search.trSafe(),
                    onTap: () => context.push(AppRoutes.search),
                  ),
                ],
              ),
              floatingActionButton: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: fabConfig.color),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                builder: (context, animatedColor, _) {
                  return FloatingActionButton.extended(
                    heroTag: 'home_fab',
                    onPressed: fabConfig.onTap,
                    backgroundColor: animatedColor ?? fabConfig.color,
                    elevation: 4,
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, anim) => RotationTransition(
                        turns: Tween(begin: 0.85, end: 1.0).animate(anim),
                        child: ScaleTransition(scale: anim, child: child),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        key: ValueKey(_selectedCategory),
                        color: Colors.white,
                      ),
                    ),
                    label: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.25),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: Text(
                        fabConfig.label,
                        key: ValueKey(fabConfig.label),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                },
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  // 1. Category Switcher (Animated sliding pill segmented tabs)
                  _buildCategorySegmentedControl(state, medState, allCalls),

                  const SizedBox(height: 14),

                  // 2. Status Metric Counters (Animated transitions on switch)
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.08),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: _selectedCategory == ItemCategory.medicineCare
                        ? Row(
                            key: const ValueKey('counters_med'),
                            children: [
                              _statusCounterCard(
                                label: AppStrings.taken.trSafe(),
                                count: medState.takenCount,
                                color: AppColors.safeGreen,
                                icon: Icons.check_circle_outline_rounded,
                              ),
                              const SizedBox(width: 8),
                              _statusCounterCard(
                                label: AppStrings.pending.trSafe(),
                                count: medState.pendingCount,
                                color: AppColors.primary,
                                icon: Icons.schedule_rounded,
                              ),
                              const SizedBox(width: 8),
                              _statusCounterCard(
                                label: AppStrings.unconfirmed.trSafe(),
                                count: medState.unconfirmedCount,
                                color: AppColors.dangerRed,
                                icon: Icons.notifications_active_outlined,
                              ),
                            ],
                          )
                        : _selectedCategory == ItemCategory.callAlert
                            ? Row(
                                key: const ValueKey('counters_call_alert'),
                                children: [
                                  _statusCounterCard(
                                    label: AppStrings.dueToday.trSafe(),
                                    count: callState is CallLoaded
                                        ? callState.dueTodayCalls.length
                                        : 0,
                                    color: AppColors.dangerRed,
                                    icon: Icons.phone_in_talk_rounded,
                                  ),
                                  const SizedBox(width: 8),
                                  _statusCounterCard(
                                    label: AppStrings.dailyCallsCount.trSafe(),
                                    count: homeCalls
                                        .where((c) => c.isDaily)
                                        .length,
                                    color: AppColors.callAlertColor,
                                    icon: Icons.repeat_rounded,
                                  ),
                                  const SizedBox(width: 8),
                                  _statusCounterCard(
                                    label:
                                        AppStrings.oneTimeCallsCount.trSafe(),
                                    count: homeCalls
                                        .where((c) => c.isOneTime)
                                        .length,
                                    color: AppColors.primary,
                                    icon: Icons.event_rounded,
                                  ),
                                ],
                              )
                            : Row(
                                key:
                                    ValueKey('counters_${_selectedCategory.name}'),
                                children: [
                                  _statusCounterCard(
                                    label: AppStrings.dueToday.trSafe(),
                                    count: tabDueToday,
                                    color: AppColors.dangerRed,
                                    icon: Icons.today_rounded,
                                  ),
                                  const SizedBox(width: 8),
                                  _statusCounterCard(
                                    label: AppStrings.dueSoon.trSafe(),
                                    count: tabUpcoming,
                                    color: AppColors.warningOrange,
                                    icon: Icons.upcoming_rounded,
                                  ),
                                  const SizedBox(width: 8),
                                  _statusCounterCard(
                                    label: AppStrings.active.trSafe(),
                                    count: tabActive,
                                    color: AppColors.safeGreen,
                                    icon: Icons.verified_outlined,
                                  ),
                                ],
                              ),
                  ),

                  const SizedBox(height: 18),

                  // 3. Section Header
                  _buildCategoryHeader(),

                  const SizedBox(height: 10),

                  // 4. Quick Feature Action Cards
                  _buildFeatureCardsGrid(),

                  const SizedBox(height: 20),

                  // 5. Category-Specific Body (Lazy ListView items with smooth entrance)
                  if (_selectedCategory == ItemCategory.medicineCare)
                    _buildMedicineCareHomeSection(context, medState)
                        .animate(
                          key: ValueKey('med_body_${_selectedCategory.name}'),
                        )
                        .fadeIn(duration: 220.ms)
                        .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic)
                  else if (_selectedCategory == ItemCategory.callAlert)
                    _buildCallAlertHomeSection(context, allCalls, callState)
                        .animate(
                          key: ValueKey('call_body_${_selectedCategory.name}'),
                        )
                        .fadeIn(duration: 220.ms)
                        .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic)
                  else ...[
                    // Urgent / Action Required Items
                    if (urgentTabItems.isNotEmpty) ...[
                      Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.dangerRed,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              AppStrings.actionRequiredCount
                                  .trSafe({'count': '${urgentTabItems.length}'}),
                              style: AppText.h3.copyWith(fontSize: 16),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      )
                          .animate(
                            key: ValueKey('urgent_hdr_${_selectedCategory.name}'),
                          )
                          .fadeIn(duration: 200.ms),
                      const SizedBox(height: 10),
                      ...urgentTabItems.map((item) {
                        return ItemSummaryCard(
                          key: ValueKey(
                              'urgent_${_selectedCategory.name}_${item.id}'),
                          item: item,
                          onTap: () => context.push(
                              AppRoutes.detailForItem(item),
                              extra: item),
                          onEdit: () =>
                              context.push(AppRoutes.addItem, extra: item),
                          onDelete: () =>
                              confirmDeleteTrackedItem(context, item),
                          quickActionLabel: !item.isTerminalStatus &&
                                  item.subcategory == ItemSubcategory.bill
                              ? AppStrings.markPaid.trSafe()
                              : !item.isTerminalStatus &&
                                      item.subcategory ==
                                          ItemSubcategory.grocery
                                  ? AppStrings.usedUp.trSafe()
                                  : null,
                          onQuickAction: !item.isTerminalStatus &&
                                  item.subcategory == ItemSubcategory.bill
                              ? () => cubit.markPaid(item.id)
                              : !item.isTerminalStatus &&
                                      item.subcategory ==
                                          ItemSubcategory.grocery
                                  ? () => cubit.markConsumed(item.id)
                                  : null,
                        )
                            .animate(
                              key: ValueKey(
                                  'anim_urgent_${_selectedCategory.name}_${item.id}'),
                            )
                            .fadeIn(duration: 220.ms)
                            .slideY(
                                begin: 0.04, end: 0, curve: Curves.easeOutCubic);
                      }),
                      const SizedBox(height: 16),
                    ],

                    // Active & Upcoming Tracked Items in this tab
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            AppStrings.categoryItemsCount.trSafe({
                              'category': _selectedCategory.localizedName,
                              'count': '${tabItems.length}',
                            }),
                            style: AppText.h3.copyWith(fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (tabItems.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            AppStrings.countActive
                                .trSafe({'count': '$tabActive'}),
                            style: AppText.bodySmall.copyWith(
                              color: AppColors.safeGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (allCategoryItems.isNotEmpty)
                          TextButton(
                            onPressed: () => context.push(
                              _selectedCategory == ItemCategory.docAlert
                                  ? AppRoutes.docAlert
                                  : AppRoutes.lifePocket,
                            ),
                            child: Text(AppStrings.viewAll.trSafe()),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (tabItems.isEmpty)
                      _buildEmptyState()
                    else
                      ...tabItems.map((item) {
                        return ItemSummaryCard(
                          key: ValueKey(
                              'all_${_selectedCategory.name}_${item.id}'),
                          item: item,
                          onTap: () => context.push(
                              AppRoutes.detailForItem(item),
                              extra: item),
                          onEdit: () =>
                              context.push(AppRoutes.addItem, extra: item),
                          onDelete: () =>
                              confirmDeleteTrackedItem(context, item),
                          quickActionLabel: !item.isTerminalStatus &&
                                  item.subcategory == ItemSubcategory.bill
                              ? AppStrings.markPaid.trSafe()
                              : !item.isTerminalStatus &&
                                      item.subcategory ==
                                          ItemSubcategory.grocery
                                  ? AppStrings.usedUp.trSafe()
                                  : null,
                          onQuickAction: !item.isTerminalStatus &&
                                  item.subcategory == ItemSubcategory.bill
                              ? () => cubit.markPaid(item.id)
                              : !item.isTerminalStatus &&
                                      item.subcategory ==
                                          ItemSubcategory.grocery
                                  ? () => cubit.markConsumed(item.id)
                                  : null,
                        )
                            .animate(
                              key: ValueKey(
                                  'anim_all_${_selectedCategory.name}_${item.id}'),
                            )
                            .fadeIn(duration: 220.ms)
                            .slideY(
                                begin: 0.04, end: 0, curve: Curves.easeOutCubic);
                      }),
                  ],
                ],
              ),
            );

            if (hasShellScope) return scaffold;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                gradient: AppColors.scaffoldGradientForCategory(
                  context,
                  _selectedCategory,
                ),
              ),
              child: scaffold,
            );
          },
        );
      },
    );
  }

  /// Segmented Control with animated sliding highlight capsule
  Widget _buildCategorySegmentedControl(ItemsState state, MedicineState medState,
      List<CallReminderEntity> allCalls) {
    final categories = [
      (
        category: ItemCategory.lifePocket,
        label: AppStrings.lifePocket.trSafe(),
        icon: Icons.account_balance_wallet_outlined,
        activeIcon: Icons.account_balance_wallet_rounded,
        color: AppColors.lifePocketColor,
        count: state.items
            .where((e) =>
                e.category == ItemCategory.lifePocket && _isHomeActiveItem(e))
            .length,
      ),
      (
        category: ItemCategory.callAlert,
        label: AppStrings.callAlert.trSafe(),
        icon: Icons.call_outlined,
        activeIcon: Icons.call_rounded,
        color: AppColors.callAlertColor,
        count: allCalls.where((c) => c.isActive && !c.isCompleted).length,
      ),
      (
        category: ItemCategory.docAlert,
        label: AppStrings.docAlert.trSafe(),
        icon: Icons.shield_outlined,
        activeIcon: Icons.shield_rounded,
        color: AppColors.docAlertColor,
        count: state.items
            .where((e) =>
                e.category == ItemCategory.docAlert && _isHomeActiveItem(e))
            .length,
      ),
      (
        category: ItemCategory.medicineCare,
        label: AppStrings.medicineCare.trSafe(),
        icon: Icons.medication_outlined,
        activeIcon: Icons.medication_rounded,
        color: AppColors.medicineCareColor,
        count: medState.medicines.where((m) => m.isActive).length,
      ),
    ];

    final activeIdx =
        categories.indexWhere((c) => c.category == _selectedCategory).clamp(0, 3);
    final activeColor = categories[activeIdx].color;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.cardBorderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.16 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / categories.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: activeIdx * slotWidth,
                top: 0,
                bottom: 0,
                width: slotWidth,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  decoration: BoxDecoration(
                    color: activeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: activeColor.withValues(alpha: 0.65),
                      width: 1.2,
                    ),
                  ),
                ),
              ),
              Row(
                children: categories.map((tab) {
                  return _categoryTabPill(
                    category: tab.category,
                    label: tab.label,
                    icon: tab.icon,
                    activeIcon: tab.activeIcon,
                    activeColor: tab.color,
                    count: tab.count,
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _categoryTabPill({
    required ItemCategory category,
    required String label,
    required IconData icon,
    required IconData activeIcon,
    required Color activeColor,
    required int count,
  }) {
    final isSelected = _selectedCategory == category;
    final color = isSelected ? activeColor : AppColors.textSecondary;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () {
            setState(() => _selectedCategory = category);
            CategoryGradientScope.read(context)?.value = category;
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.15 : 1.0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      isSelected ? activeIcon : icon,
                      key: ValueKey('${category.name}_$isSelected'),
                      size: 19,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryHeader() {
    final String title;
    final String subtitle;
    final Color accentColor;
    switch (_selectedCategory) {
      case ItemCategory.lifePocket:
        title = AppStrings.lifePocket.trSafe();
        subtitle = AppStrings.lifePocketHeaderSub.trSafe();
        accentColor = AppColors.lifePocketColor;
        break;
      case ItemCategory.callAlert:
        title = AppStrings.callAlert.trSafe();
        subtitle = AppStrings.callAlertHeaderSub.trSafe();
        accentColor = AppColors.callAlertColor;
        break;
      case ItemCategory.docAlert:
        title = AppStrings.docAlert.trSafe();
        subtitle = AppStrings.docAlertHeaderSub.trSafe();
        accentColor = AppColors.docAlertColor;
        break;
      case ItemCategory.medicineCare:
        title = AppStrings.medicineCare.trSafe();
        subtitle = AppStrings.medicineCareHeaderSub.trSafe();
        accentColor = AppColors.medicineCareColor;
        break;
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(-0.04, 0),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: Row(
        key: ValueKey('header_${_selectedCategory.name}'),
        children: [
          Container(
            width: 4,
            height: 30,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.h3.copyWith(fontSize: 18),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accentColor.withValues(alpha: 0.85),
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCardsGrid() {
    final List<HomeFeatureItem> cards = _getFeatureItemsForTab();

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      child: Column(
        key: ValueKey('grid_${_selectedCategory.name}'),
        children: [
          Row(
            children: [
              Expanded(
                child: HomeFeatureCard(item: cards[0])
                    .animate()
                    .fadeIn(duration: 200.ms)
                    .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HomeFeatureCard(item: cards[1])
                    .animate(delay: 40.ms)
                    .fadeIn(duration: 200.ms)
                    .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: HomeFeatureCard(item: cards[2])
                    .animate(delay: 80.ms)
                    .fadeIn(duration: 200.ms)
                    .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HomeFeatureCard(item: cards[3])
                    .animate(delay: 120.ms)
                    .fadeIn(duration: 200.ms)
                    .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<HomeFeatureItem> _getFeatureItemsForTab() {
    switch (_selectedCategory) {
      case ItemCategory.lifePocket:
        return [
          HomeFeatureItem(
            title: AppStrings.billsAndReceipts.trSafe(),
            subtitle: AppStrings.purchaseRecords.trSafe(),
            icon: Icons.receipt_long_rounded,
            iconColor: const Color(0xFF2563EB),
            lightBgColor: const Color(0xFFEFF6FF),
            darkBgColor: const Color(0xFF1E293B),
            lightBorderColor: const Color(0xFFDBEAFE),
            darkBorderColor: const Color(0xFF2563EB).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {'subcategory': ItemSubcategory.bill, 'title': ''},
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.warranties.trSafe(),
            subtitle: AppStrings.productProtection.trSafe(),
            icon: Icons.verified_user_rounded,
            iconColor: const Color(0xFF16A34A),
            lightBgColor: const Color(0xFFF0FDF4),
            darkBgColor: const Color(0xFF14532D).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFDCFCE7),
            darkBorderColor: const Color(0xFF16A34A).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {'subcategory': ItemSubcategory.warranty, 'title': ''},
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.subscriptions.trSafe(),
            subtitle: AppStrings.recurringPayments.trSafe(),
            icon: Icons.autorenew_rounded,
            iconColor: const Color(0xFFD97706),
            lightBgColor: const Color(0xFFFEFCE8),
            darkBgColor: const Color(0xFF713F12).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFFEF08A),
            darkBorderColor: const Color(0xFFD97706).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {'subcategory': ItemSubcategory.subscription, 'title': ''},
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.payments.trSafe(),
            subtitle: AppStrings.upcomingDues.trSafe(),
            icon: Icons.account_balance_wallet_rounded,
            iconColor: const Color(0xFF9333EA),
            lightBgColor: const Color(0xFFFAF5FF),
            darkBgColor: const Color(0xFF3B0764).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFF3E8FF),
            darkBorderColor: const Color(0xFF9333EA).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {'subcategory': ItemSubcategory.insurance, 'title': ''},
            ),
          ),
        ];

      case ItemCategory.callAlert:
        return [
          HomeFeatureItem(
            title: AppStrings.familyCalls.trSafe(),
            subtitle: AppStrings.parentsAndCheckIns.trSafe(),
            icon: Icons.family_restroom_rounded,
            iconColor: const Color(0xFF059669),
            lightBgColor: const Color(0xFFECFDF5),
            darkBgColor: const Color(0xFF064E3B).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFD1FAE5),
            darkBorderColor: const Color(0xFF059669).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.callAdd,
              extra: {
                'frequency': CallFrequency.daily,
                'note': AppStrings.familyCalls.trSafe(),
              },
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.doctorAndClinic.trSafe(),
            subtitle: AppStrings.appointmentsAndFollowUps.trSafe(),
            icon: Icons.local_hospital_rounded,
            iconColor: const Color(0xFF2563EB),
            lightBgColor: const Color(0xFFEFF6FF),
            darkBgColor: const Color(0xFF1E293B),
            lightBorderColor: const Color(0xFFDBEAFE),
            darkBorderColor: const Color(0xFF2563EB).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.callAdd,
              extra: {
                'frequency': CallFrequency.oneTime,
                'note': AppStrings.doctorAndClinic.trSafe(),
              },
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.workAndClients.trSafe(),
            subtitle: AppStrings.meetingsAndCallbacks.trSafe(),
            icon: Icons.work_outline_rounded,
            iconColor: const Color(0xFFD97706),
            lightBgColor: const Color(0xFFFEFCE8),
            darkBgColor: const Color(0xFF713F12).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFFEF08A),
            darkBorderColor: const Color(0xFFD97706).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.callAdd,
              extra: {
                'frequency': CallFrequency.oneTime,
                'note': AppStrings.workAndClients.trSafe(),
              },
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.oneTimeCallCard.trSafe(),
            subtitle: AppStrings.specificDateReminder.trSafe(),
            icon: Icons.event_available_rounded,
            iconColor: const Color(0xFF9333EA),
            lightBgColor: const Color(0xFFFAF5FF),
            darkBgColor: const Color(0xFF3B0764).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFF3E8FF),
            darkBorderColor: const Color(0xFF9333EA).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.callAdd,
              extra: {
                'frequency': CallFrequency.oneTime,
              },
            ),
          ),
        ];

      case ItemCategory.docAlert:
        return [
          HomeFeatureItem(
            title: AppStrings.drivingLicence.trSafe(),
            subtitle: AppStrings.dlSmartCardInfo.trSafe(),
            icon: Icons.badge_rounded,
            iconColor: const Color(0xFF2563EB),
            lightBgColor: const Color(0xFFEFF6FF),
            darkBgColor: const Color(0xFF1E293B),
            lightBorderColor: const Color(0xFFDBEAFE),
            darkBorderColor: const Color(0xFF2563EB).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {
                'subcategory': ItemSubcategory.document,
                'title': AppStrings.drivingLicence.trSafe(),
              },
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.vehicleRcAndPuc.trSafe(),
            subtitle: AppStrings.registrationAndEmission.trSafe(),
            icon: Icons.directions_car_rounded,
            iconColor: const Color(0xFF16A34A),
            lightBgColor: const Color(0xFFF0FDF4),
            darkBgColor: const Color(0xFF14532D).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFDCFCE7),
            darkBorderColor: const Color(0xFF16A34A).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {
                'subcategory': ItemSubcategory.document,
                'title': AppStrings.vehicleRcTitle.trSafe(),
              },
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.passportAndVisa.trSafe(),
            subtitle: AppStrings.travelAndOfficialIds.trSafe(),
            icon: Icons.flight_takeoff_rounded,
            iconColor: const Color(0xFFD97706),
            lightBgColor: const Color(0xFFFEFCE8),
            darkBgColor: const Color(0xFF713F12).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFFEF08A),
            darkBorderColor: const Color(0xFFD97706).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {
                'subcategory': ItemSubcategory.document,
                'title': AppStrings.passportTitle.trSafe(),
              },
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.identityAndCards.trSafe(),
            subtitle: AppStrings.aadhaarPanCertificates.trSafe(),
            icon: Icons.credit_card_rounded,
            iconColor: const Color(0xFF9333EA),
            lightBgColor: const Color(0xFFFAF5FF),
            darkBgColor: const Color(0xFF3B0764).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFF3E8FF),
            darkBorderColor: const Color(0xFF9333EA).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {
                'subcategory': ItemSubcategory.document,
                'title': AppStrings.identityCardTitle.trSafe(),
                'noExpiry': true,
              },
            ),
          ),
        ];

      case ItemCategory.medicineCare:
        return [
          HomeFeatureItem(
            title: AppStrings.todaysDoses.trSafe(),
            subtitle: AppStrings.nextAndPendingPills.trSafe(),
            icon: Icons.alarm_rounded,
            iconColor: const Color(0xFF2563EB),
            lightBgColor: const Color(0xFFEFF6FF),
            darkBgColor: const Color(0xFF1E293B),
            lightBorderColor: const Color(0xFFDBEAFE),
            darkBorderColor: const Color(0xFF2563EB).withValues(alpha: 0.4),
            onTap: () => context.push(AppRoutes.medicineToday),
          ),
          HomeFeatureItem(
            title: AppStrings.addMedicine.trSafe(),
            subtitle: AppStrings.prescriptionAndTimings.trSafe(),
            icon: Icons.medication_rounded,
            iconColor: const Color(0xFF16A34A),
            lightBgColor: const Color(0xFFF0FDF4),
            darkBgColor: const Color(0xFF14532D).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFDCFCE7),
            darkBorderColor: const Color(0xFF16A34A).withValues(alpha: 0.4),
            onTap: () => context.push(AppRoutes.medicineAdd),
          ),
          HomeFeatureItem(
            title: AppStrings.doseHistory.trSafe(),
            subtitle: AppStrings.adherenceLogs.trSafe(),
            icon: Icons.history_rounded,
            iconColor: const Color(0xFFD97706),
            lightBgColor: const Color(0xFFFEFCE8),
            darkBgColor: const Color(0xFF713F12).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFFEF08A),
            darkBorderColor: const Color(0xFFD97706).withValues(alpha: 0.4),
            onTap: () => context.push(AppRoutes.medicineHistory),
          ),
          HomeFeatureItem(
            title: AppStrings.familyCare.trSafe(),
            subtitle: AppStrings.caregiverAlerts.trSafe(),
            icon: Icons.family_restroom_rounded,
            iconColor: const Color(0xFF9333EA),
            lightBgColor: const Color(0xFFFAF5FF),
            darkBgColor: const Color(0xFF3B0764).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFF3E8FF),
            darkBorderColor: const Color(0xFF9333EA).withValues(alpha: 0.4),
            onTap: () => context.push(AppRoutes.medicineFamily),
          ),
        ];
    }
  }

  _FabConfig _getFabConfig() {
    switch (_selectedCategory) {
      case ItemCategory.lifePocket:
        return _FabConfig(
          label: AppStrings.addBillWarranty.trSafe(),
          color: AppColors.lifePocketColor,
          onTap: () => context.push(
            AppRoutes.addItem,
            extra: {'subcategory': ItemSubcategory.bill},
          ),
        );
      case ItemCategory.callAlert:
        return _FabConfig(
          label: AppStrings.addCallAlert.trSafe(),
          color: AppColors.callAlertColor,
          onTap: () => context.push(AppRoutes.callAdd),
        );
      case ItemCategory.docAlert:
        return _FabConfig(
          label: AppStrings.addDocument.trSafe(),
          color: AppColors.docAlertColor,
          onTap: () => context.push(
            AppRoutes.addItem,
            extra: {'subcategory': ItemSubcategory.document},
          ),
        );
      case ItemCategory.medicineCare:
        return _FabConfig(
          label: AppStrings.addMedicine.trSafe(),
          color: AppColors.medicineCareColor,
          onTap: () => context.push(AppRoutes.medicineAdd),
        );
    }
  }

  Widget _buildEmptyState() {
    final String title;
    final String description;
    final IconData icon;

    switch (_selectedCategory) {
      case ItemCategory.lifePocket:
        title = AppStrings.noLifePocketTitle.trSafe();
        description = AppStrings.noLifePocketDesc.trSafe();
        icon = Icons.receipt_long_rounded;
        break;
      case ItemCategory.callAlert:
        title = AppStrings.noCallAlertsTitle.trSafe();
        description = AppStrings.noCallAlertsDesc.trSafe();
        icon = Icons.call_rounded;
        break;
      case ItemCategory.docAlert:
        title = AppStrings.noDocAlertTitle.trSafe();
        description = AppStrings.noDocAlertDesc.trSafe();
        icon = Icons.shield_rounded;
        break;
      case ItemCategory.medicineCare:
        title = AppStrings.noMedicinesTitle.trSafe();
        description = AppStrings.noMedicinesDesc.trSafe();
        icon = Icons.medication_rounded;
        break;
    }

    return EmptyStateView(
      icon: icon,
      title: title,
      description: description,
    );
  }

  Widget _buildCallAlertHomeSection(
    BuildContext context,
    List<CallReminderEntity> allCalls,
    CallState? callState,
  ) {
    if (callState is CallLoading || callState is CallInitial) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final homeCalls =
        allCalls.where((c) => c.isActive && !c.isCompleted).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                AppStrings.categoryItemsCount.trSafe({
                  'category': AppStrings.callAlert.trSafe(),
                  'count': '${homeCalls.length}',
                }),
                style: AppText.h3.copyWith(fontSize: 16),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (allCalls.isNotEmpty)
              TextButton(
                onPressed: () => context.push(AppRoutes.callAlert),
                child: Text(AppStrings.viewAll.trSafe()),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (homeCalls.isEmpty)
          _buildEmptyState()
        else
          ...homeCalls.map((call) {
            return CallReminderCard(
              key: ValueKey('home_call_${call.id}'),
              call: call,
              onTap: () => context.push(AppRoutes.callDetail, extra: call),
              onCallTap: () => triggerDialpadWithFeedback(
                context,
                () => context.read<CallCubit>().openDialpadForCall(call),
                call.phoneNumber,
              ),
              onMarkCalled: () => context.read<CallCubit>().markCalled(call.id),
              onToggleActive: () => context
                  .read<CallCubit>()
                  .toggleActiveStatus(call.id, !call.isActive),
              onEdit: () => context.push(AppRoutes.callAdd, extra: call),
              onDelete: () =>
                  context.read<CallCubit>().deleteCallReminder(call.id),
            )
                .animate(key: ValueKey('anim_home_call_${call.id}'))
                .fadeIn(duration: 220.ms)
                .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic);
          }),
      ],
    );
  }

  Widget _buildMedicineCareHomeSection(
      BuildContext context, MedicineState medState) {
    final nextDose = medState.nextDose;
    final todayDoses = medState.todayDoses;
    final homeDoses = todayDoses
        .where((d) =>
            d.status != DoseStatus.taken && d.status != DoseStatus.skipped)
        .toList();
    final cubit = context.read<MedicineCubit>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Next Dose Hero Banner if exists
        if (nextDose != null) ...[
          Container(
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.medicineCareColor.withValues(alpha: 0.3),
                width: 1.2,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => context.push(
                  AppRoutes.medicineDetail,
                  extra: MedicineDetailArgs(
                    medicine: nextDose.medicine,
                    dose: nextDose,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.medicineCareColor
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.alarm_rounded,
                              color: AppColors.medicineCareColor,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                AppStrings.upcomingDose.trSafe(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.medicineCareColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatDoseTime(nextDose.scheduledTime),
                      style: AppText.timeDisplay,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  nextDose.medicine.name,
                  style: AppText.h2.copyWith(fontSize: 19),
                ),
                const SizedBox(height: 2),
                Text(
                  '${nextDose.medicine.dosage} • ${nextDose.medicine.instructions.localizedLabel}',
                  style: AppText.bodyMedium,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.safeGreen,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle_rounded, size: 18),
                        label: Text(
                          AppStrings.markTaken.trSafe(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        onPressed: () => cubit.markDoseTaken(nextDose),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () =>
                            cubit.snoozeDose(nextDose, minutes: 15),
                        child: Text(
                          AppStrings.snooze15m.trSafe(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],

        // Schedule Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                AppStrings.todaysScheduleCount
                    .trSafe({'count': '${homeDoses.length}'}),
                style: AppText.h3.copyWith(fontSize: 16),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (todayDoses.isNotEmpty || medState.medicines.isNotEmpty)
              TextButton(
                onPressed: () => context.push(AppRoutes.medicineToday),
                child: Text(AppStrings.viewAll.trSafe()),
              ),
          ],
        ),
        const SizedBox(height: 8),

        if (homeDoses.isEmpty)
          _buildEmptyState()
        else
          ...homeDoses
              .map((dose) => _buildMedicineScheduleCard(context, dose)),
      ],
    );
  }

  String _formatDoseTime(String hhmm) {
    try {
      final parts = hhmm.split(':');
      final time =
          TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
      final minute = time.minute.toString().padLeft(2, '0');
      final period = time.period == DayPeriod.am
          ? AppStrings.amLabel.trSafe()
          : AppStrings.pmLabel.trSafe();
      return '$hour:$minute $period';
    } catch (_) {
      return hhmm;
    }
  }

  Future<void> _confirmDeleteMedicine(
      BuildContext context, MedicineEntity medicine) async {
    final cubit = context.read<MedicineCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.deleteMedicineTitle.trSafe()),
        content: Text(
          AppStrings.deleteMedicineConfirm.trSafe({'name': medicine.name}),
          style: AppText.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.keepMedicine.trSafe()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppStrings.deleteMedicine.trSafe()),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await cubit.deleteMedicine(medicine.id);
      if (context.mounted) {
        showToast(
          context,
          AppStrings.medicineDeletedToast.trSafe({'name': medicine.name}),
          type: ToastType.info,
          icon: Icons.delete_rounded,
        );
      }
    }
  }

  Widget _buildMedicineScheduleCard(BuildContext context, DoseLogEntity dose) {
    final cubit = context.read<MedicineCubit>();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push(
            AppRoutes.medicineDetail,
            extra: MedicineDetailArgs(
              medicine: dose.medicine,
              dose: dose,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.medicineCareColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                dose.medicine.medicineType.icon,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dose.medicine.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${dose.medicine.dosage} • ${dose.medicine.instructions.localizedLabel}',
                  style: AppText.bodySmall,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatDoseTime(dose.scheduledTime),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 18,
                      color: context.textSecondaryColor,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 150),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tooltip: AppStrings.options.trSafe(),
                    onSelected: (val) async {
                      if (val == 'edit') {
                        await context.push(AppRoutes.medicineAdd,
                            extra: dose.medicine);
                      } else if (val == 'toggle_active') {
                        await cubit.setMedicineActive(dose.medicine.id, false);
                        if (context.mounted) {
                          showToast(
                            context,
                            AppStrings.medPausedToast
                                .trSafe({'name': dose.medicine.name}),
                            type: ToastType.info,
                          );
                        }
                      } else if (val == 'delete') {
                        await _confirmDeleteMedicine(context, dose.medicine);
                      } else if (val == 'skip') {
                        await cubit.markDoseSkipped(dose);
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined,
                                size: 18, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(AppStrings.editSchedule.trSafe()),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'toggle_active',
                        child: Row(
                          children: [
                            const Icon(Icons.pause_circle_outline_rounded,
                                size: 18, color: AppColors.warningOrange),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(AppStrings.stopPauseCourse.trSafe()),
                            ),
                          ],
                        ),
                      ),
                      if (dose.isPending)
                        PopupMenuItem(
                          value: 'skip',
                          child: Row(
                            children: [
                              Icon(Icons.close_rounded,
                                  size: 18, color: AppColors.textMuted),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(AppStrings.skipDose.trSafe()),
                              ),
                            ],
                          ),
                        ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            const Icon(Icons.delete_outline_rounded,
                                size: 18, color: AppColors.dangerRed),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                AppStrings.delete.trSafe(),
                                style: const TextStyle(color: AppColors.dangerRed),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (dose.isTaken)
                Text(
                  AppStrings.takenTick.trSafe(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.safeGreen,
                  ),
                )
              else if (dose.status == DoseStatus.snoozed)
                Text(
                  AppStrings.snoozedClock.trSafe(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                )
              else if (dose.isSkipped)
                Text(
                  AppStrings.skippedCross.trSafe(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                )
              else
                InkWell(
                  onTap: () => cubit.markDoseTaken(dose),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color:
                          AppColors.medicineCareColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      AppStrings.takeDose.trSafe(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.medicineCareColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
          ),
        ),
      ),
    );
  }

  Widget _statusCounterCard({
    required String label,
    required int count,
    required Color color,
    IconData? icon,
  }) {
    final isHighlighted = count > 0;
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isHighlighted
              ? Color.lerp(
                  context.surfaceColor,
                  color,
                  context.isDark ? 0.14 : 0.05,
                )
              : context.surfaceColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isHighlighted
                ? color.withValues(alpha: context.isDark ? 0.45 : 0.28)
                : context.cardBorderColor,
            width: isHighlighted ? 1.2 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 14,
                    color: color.withValues(alpha: 0.85),
                  ),
                  const SizedBox(width: 4),
                ],
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: count),
                  duration: const Duration(milliseconds: 340),
                  curve: Curves.easeOutCubic,
                  builder: (context, animatedCount, _) {
                    return Text(
                      '$animatedCount',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppText.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _FabConfig {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _FabConfig({
    required this.label,
    required this.color,
    required this.onTap,
  });
}
