import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_routes.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/enums/item_enums.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../medicine_care/cubit/medicine_cubit.dart';
import '../../medicine_care/cubit/medicine_state.dart';
import '../../medicine_care/domain/entities/dose_log_entity.dart';
import '../../medicine_care/domain/entities/medicine_entity.dart';
import '../../tracked_items/cubit/items_cubit.dart';
import '../../tracked_items/cubit/items_state.dart';
import '../widgets/home_feature_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  ItemCategory _selectedCategory = ItemCategory.lifePocket;

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context)?.locale;
    return BlocBuilder<ItemsCubit, ItemsState>(
      builder: (context, state) {
        return BlocBuilder<MedicineCubit, MedicineState>(
          builder: (context, medState) {
            final cubit = context.read<ItemsCubit>();
            final tabItems = state.items
                .where((e) => e.category == _selectedCategory)
                .toList();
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

            return Scaffold(
              backgroundColor: Colors.transparent,
              appBar: KeepRemindAppBar(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.bookmark_added_rounded,
                    color: Colors.white,
                    size: 20,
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
              floatingActionButton: FloatingActionButton.extended(
                heroTag: 'home_fab',
                onPressed: fabConfig.onTap,
                backgroundColor: fabConfig.color,
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: Text(
                  fabConfig.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  // 1. Category Switcher (Calm, pill segmented tabs)
                  _buildCategorySegmentedControl(state, medState),

                  const SizedBox(height: 14),

                  // 2. Status Metric Counters
                  if (_selectedCategory == ItemCategory.medicineCare)
                    Row(
                      children: [
                        _statusCounterCard(
                          label: AppStrings.taken.trSafe(),
                          count: medState.takenCount,
                          color: AppColors.safeGreen,
                        ),
                        const SizedBox(width: 8),
                        _statusCounterCard(
                          label: AppStrings.pending.trSafe(),
                          count: medState.pendingCount,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        _statusCounterCard(
                          label: AppStrings.unconfirmed.trSafe(),
                          count: medState.unconfirmedCount,
                          color: AppColors.dangerRed,
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        _statusCounterCard(
                          label: AppStrings.dueToday.trSafe(),
                          count: tabDueToday,
                          color: AppColors.dangerRed,
                        ),
                        const SizedBox(width: 8),
                        _statusCounterCard(
                          label: AppStrings.dueSoon.trSafe(),
                          count: tabUpcoming,
                          color: AppColors.warningOrange,
                        ),
                        const SizedBox(width: 8),
                        _statusCounterCard(
                          label: AppStrings.active.trSafe(),
                          count: tabActive,
                          color: AppColors.safeGreen,
                        ),
                      ],
                    ),

                  const SizedBox(height: 18),

                  // 3. Section Header
                  _buildCategoryHeader(),

                  const SizedBox(height: 10),

                  // 4. Quick Feature Action Cards
                  _buildFeatureCardsGrid(),

                  const SizedBox(height: 20),

                  // 5. Category-Specific Body
                  if (_selectedCategory == ItemCategory.medicineCare) ...[
                    _buildMedicineCareHomeSection(context, medState),
                  ] else ...[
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
                      ),
                      const SizedBox(height: 10),
                      ...urgentTabItems.map((item) {
                        return ItemSummaryCard(
                          item: item,
                          onTap: () =>
                              context.push(AppRoutes.itemDetail, extra: item),
                          quickActionLabel:
                              item.subcategory == ItemSubcategory.bill
                                  ? AppStrings.markPaid.trSafe()
                                  : item.subcategory == ItemSubcategory.grocery
                                      ? AppStrings.usedUp.trSafe()
                                      : null,
                          onQuickAction:
                              item.subcategory == ItemSubcategory.bill
                                  ? () => cubit.markPaid(item.id)
                                  : item.subcategory == ItemSubcategory.grocery
                                      ? () => cubit.markConsumed(item.id)
                                      : null,
                        );
                      }),
                      const SizedBox(height: 16),
                    ],

                    // All Tracked Items in this tab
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
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (tabItems.isEmpty)
                      _buildEmptyState()
                    else
                      ...tabItems.map((item) {
                        return ItemSummaryCard(
                          item: item,
                          onTap: () =>
                              context.push(AppRoutes.itemDetail, extra: item),
                          quickActionLabel: item.subcategory ==
                                      ItemSubcategory.bill &&
                                  item.status != ItemStatus.completed
                              ? AppStrings.markPaid.trSafe()
                              : item.subcategory == ItemSubcategory.grocery &&
                                      item.status != ItemStatus.consumed
                                  ? AppStrings.usedUp.trSafe()
                                  : null,
                          onQuickAction: item.subcategory ==
                                      ItemSubcategory.bill &&
                                  item.status != ItemStatus.completed
                              ? () => cubit.markPaid(item.id)
                              : item.subcategory == ItemSubcategory.grocery &&
                                      item.status != ItemStatus.consumed
                                  ? () => cubit.markConsumed(item.id)
                                  : null,
                        );
                      }),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Segmented Control with calm, accessible pills
  Widget _buildCategorySegmentedControl(
      ItemsState state, MedicineState medState) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Row(
        children: [
          _categoryTabPill(
            category: ItemCategory.lifePocket,
            label: AppStrings.lifePocket.trSafe(),
            icon: Icons.account_balance_wallet_outlined,
            activeIcon: Icons.account_balance_wallet_rounded,
            activeColor: AppColors.lifePocketColor,
            count: state.items
                .where((e) => e.category == ItemCategory.lifePocket)
                .length,
          ),
          const SizedBox(width: 4),
          _categoryTabPill(
            category: ItemCategory.freshCheck,
            label: AppStrings.freshCheck.trSafe(),
            icon: Icons.apple_outlined,
            activeIcon: Icons.apple_rounded,
            activeColor: AppColors.freshCheckColor,
            count: state.items
                .where((e) => e.category == ItemCategory.freshCheck)
                .length,
          ),
          const SizedBox(width: 4),
          _categoryTabPill(
            category: ItemCategory.docAlert,
            label: AppStrings.docAlert.trSafe(),
            icon: Icons.shield_outlined,
            activeIcon: Icons.shield_rounded,
            activeColor: AppColors.docAlertColor,
            count: state.items
                .where((e) => e.category == ItemCategory.docAlert)
                .length,
          ),
          const SizedBox(width: 4),
          _categoryTabPill(
            category: ItemCategory.medicineCare,
            label: AppStrings.medicineCare.trSafe(),
            icon: Icons.medication_outlined,
            activeIcon: Icons.medication_rounded,
            activeColor: AppColors.medicineCareColor,
            count: medState.medicines.length,
          ),
        ],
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
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _selectedCategory = category),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? activeColor.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? activeColor.withValues(alpha: 0.7)
                    : Colors.transparent,
                width: 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isSelected ? activeIcon : icon,
                  size: 19,
                  color: isSelected ? activeColor : AppColors.textSecondary,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? activeColor : AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
    switch (_selectedCategory) {
      case ItemCategory.lifePocket:
        title = AppStrings.lifePocket.trSafe();
        subtitle = AppStrings.lifePocketHeaderSub.trSafe();
        break;
      case ItemCategory.freshCheck:
        title = AppStrings.freshCheck.trSafe();
        subtitle = AppStrings.freshCheckHeaderSub.trSafe();
        break;
      case ItemCategory.docAlert:
        title = AppStrings.docAlert.trSafe();
        subtitle = AppStrings.docAlertHeaderSub.trSafe();
        break;
      case ItemCategory.medicineCare:
        title = AppStrings.medicineCare.trSafe();
        subtitle = AppStrings.medicineCareHeaderSub.trSafe();
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppText.h3.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureCardsGrid() {
    final List<HomeFeatureItem> cards = _getFeatureItemsForTab();

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: HomeFeatureCard(item: cards[0])),
            const SizedBox(width: 10),
            Expanded(child: HomeFeatureCard(item: cards[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: HomeFeatureCard(item: cards[2])),
            const SizedBox(width: 10),
            Expanded(child: HomeFeatureCard(item: cards[3])),
          ],
        ),
      ],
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

      case ItemCategory.freshCheck:
        return [
          HomeFeatureItem(
            title: AppStrings.dairyAndFridge.trSafe(),
            subtitle: AppStrings.milkAndPerishables.trSafe(),
            icon: Icons.kitchen_rounded,
            iconColor: const Color(0xFF2563EB),
            lightBgColor: const Color(0xFFEFF6FF),
            darkBgColor: const Color(0xFF1E293B),
            lightBorderColor: const Color(0xFFDBEAFE),
            darkBorderColor: const Color(0xFF2563EB).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {
                'subcategory': ItemSubcategory.grocery,
                'storageLocation': StorageLocation.fridge,
                'title': AppStrings.milkDairyTitle.trSafe(),
              },
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.pantryAndStaples.trSafe(),
            subtitle: AppStrings.grainsAndSnacks.trSafe(),
            icon: Icons.inventory_2_rounded,
            iconColor: const Color(0xFFD97706),
            lightBgColor: const Color(0xFFFEFCE8),
            darkBgColor: const Color(0xFF713F12).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFFEF08A),
            darkBorderColor: const Color(0xFFD97706).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {
                'subcategory': ItemSubcategory.grocery,
                'storageLocation': StorageLocation.pantry,
              },
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.fruitsAndVeggies.trSafe(),
            subtitle: AppStrings.freshFarmProduce.trSafe(),
            icon: Icons.apple_rounded,
            iconColor: const Color(0xFF16A34A),
            lightBgColor: const Color(0xFFF0FDF4),
            darkBgColor: const Color(0xFF14532D).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFDCFCE7),
            darkBorderColor: const Color(0xFF16A34A).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {
                'subcategory': ItemSubcategory.grocery,
                'storageLocation': StorageLocation.fridge,
                'title': AppStrings.freshProduceTitle.trSafe(),
              },
            ),
          ),
          HomeFeatureItem(
            title: AppStrings.medicinesAndCare.trSafe(),
            subtitle: AppStrings.tabletsAndSyrups.trSafe(),
            icon: Icons.medication_rounded,
            iconColor: const Color(0xFF9333EA),
            lightBgColor: const Color(0xFFFAF5FF),
            darkBgColor: const Color(0xFF3B0764).withValues(alpha: 0.35),
            lightBorderColor: const Color(0xFFF3E8FF),
            darkBorderColor: const Color(0xFF9333EA).withValues(alpha: 0.4),
            onTap: () => context.push(
              AppRoutes.addItem,
              extra: {
                'subcategory': ItemSubcategory.grocery,
                'storageLocation': StorageLocation.medicineBox,
                'title': AppStrings.medicineSyrupTitle.trSafe(),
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
      case ItemCategory.freshCheck:
        return _FabConfig(
          label: AppStrings.addFoodGrocery.trSafe(),
          color: AppColors.freshCheckColor,
          onTap: () => context.push(
            AppRoutes.addItem,
            extra: {'subcategory': ItemSubcategory.grocery},
          ),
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
      case ItemCategory.freshCheck:
        title = AppStrings.noFreshCheckTitle.trSafe();
        description = AppStrings.noFreshCheckDesc.trSafe();
        icon = Icons.kitchen_rounded;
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
      actionLabel: AppStrings.addFirstItem.trSafe(),
      actionIcon: Icons.add_rounded,
      onAction: _getFabConfig().onTap,
    );
  }

  Widget _buildMedicineCareHomeSection(
      BuildContext context, MedicineState medState) {
    final nextDose = medState.nextDose;
    final todayDoses = medState.todayDoses;
    final cubit = context.read<MedicineCubit>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Next Dose Hero Banner if exists
        if (nextDose != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.medicineCareColor.withValues(alpha: 0.3),
                width: 1.2,
              ),
            ),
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
          const SizedBox(height: 18),
        ],

        // Schedule Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                AppStrings.todaysScheduleCount
                    .trSafe({'count': '${todayDoses.length}'}),
                style: AppText.h3.copyWith(fontSize: 16),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (todayDoses.isNotEmpty)
              TextButton(
                onPressed: () => context.push(AppRoutes.medicineToday),
                child: Text(AppStrings.viewAll.trSafe()),
              ),
          ],
        ),
        const SizedBox(height: 8),

        if (todayDoses.isEmpty)
          _buildEmptyState()
        else
          ...todayDoses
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.cardBorderColor),
      ),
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
    );
  }

  Widget _statusCounterCard({
    required String label,
    required int count,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.cardBorderColor),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppText.bodySmall.copyWith(
                fontWeight: FontWeight.w500,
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
