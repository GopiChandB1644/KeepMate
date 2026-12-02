import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_routes.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/enums/item_enums.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../shared/widgets/detail_components.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../tracked_items/cubit/items_cubit.dart';
import '../../tracked_items/cubit/items_state.dart';

class DocAlertPage extends StatefulWidget {
  const DocAlertPage({super.key});

  @override
  State<DocAlertPage> createState() => _DocAlertPageState();
}

class _DocAlertPageState extends State<DocAlertPage> {
  String?
      _selectedFilter; // null = all, 'dl_vehicle', 'passport_id', 'insurance'

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      category: ItemCategory.docAlert,
      appBar: KeepRemindAppBar(
        title: AppStrings.docAlert.trSafe(),
        subtitle: AppStrings.docAlertSub.trSafe(),
        showBack: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'doc_alert_fab',
        onPressed: () => context.push(
          AppRoutes.addItem,
          extra: ItemSubcategory.document,
        ),
        backgroundColor: AppColors.docAlertColor,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          AppStrings.addDocument.trSafe(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      body: BlocBuilder<ItemsCubit, ItemsState>(
        builder: (context, state) {
          final allDocItems = state.items.where((e) {
            return e.category == ItemCategory.docAlert ||
                e.subcategory == ItemSubcategory.document ||
                e.subcategory == ItemSubcategory.insurance;
          }).toList();

          final displayed = allDocItems.where((e) {
            if (_selectedFilter == 'dl_vehicle') {
              final title = e.title.toLowerCase();
              return title.contains('dl') ||
                  title.contains('driving') ||
                  title.contains('licence') ||
                  title.contains('license') ||
                  title.contains('rc') ||
                  title.contains('puc') ||
                  title.contains('vehicle');
            } else if (_selectedFilter == 'passport_id') {
              final title = e.title.toLowerCase();
              return title.contains('passport') ||
                  title.contains('visa') ||
                  title.contains('aadhaar') ||
                  title.contains('pan') ||
                  title.contains('id') ||
                  title.contains('identity');
            } else if (_selectedFilter == 'insurance') {
              return e.subcategory == ItemSubcategory.insurance ||
                  e.title.toLowerCase().contains('insurance');
            }
            return true;
          }).toList();

          final activeCount =
              displayed.where((e) => e.status == ItemStatus.active).length;
          final urgentCount = displayed
              .where((e) =>
                  e.status == ItemStatus.dueToday ||
                  e.status == ItemStatus.expired)
              .length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    _filterChip(
                      label: AppStrings.allCount
                          .trSafe({'count': '${allDocItems.length}'}),
                      selected: _selectedFilter == null,
                      onSelected: () => setState(() => _selectedFilter = null),
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: AppStrings.licencesAndVehicle.trSafe(),
                      icon: Icons.directions_car_outlined,
                      selected: _selectedFilter == 'dl_vehicle',
                      onSelected: () =>
                          setState(() => _selectedFilter = 'dl_vehicle'),
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: AppStrings.passportsAndIds.trSafe(),
                      icon: Icons.badge_outlined,
                      selected: _selectedFilter == 'passport_id',
                      onSelected: () =>
                          setState(() => _selectedFilter = 'passport_id'),
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: AppStrings.insurance.trSafe(),
                      icon: Icons.health_and_safety_outlined,
                      selected: _selectedFilter == 'insurance',
                      onSelected: () =>
                          setState(() => _selectedFilter = 'insurance'),
                    ),
                  ],
                ),
              ),

              // Summary counter
              if (displayed.isNotEmpty)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          AppStrings.countDocuments
                              .trSafe({'count': '${displayed.length}'}),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (urgentCount > 0) ...[
                            Text(
                              AppStrings.countExpiringSoon
                                  .trSafe({'count': '$urgentCount'}),
                              style: AppText.bodySmall.copyWith(
                                color: AppColors.dangerRed,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            AppStrings.countActive
                                .trSafe({'count': '$activeCount'}),
                            style: AppText.bodySmall.copyWith(
                              color: AppColors.safeGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              Expanded(
                child: displayed.isEmpty
                    ? EmptyStateView(
                        icon: Icons.badge_outlined,
                        title: allDocItems.isEmpty
                            ? AppStrings.noDocsYetTitle.trSafe()
                            : AppStrings.noMatchingDocsTitle.trSafe(),
                        description: allDocItems.isEmpty
                            ? AppStrings.noDocsYetDesc.trSafe()
                            : AppStrings.noMatchingDocsDesc.trSafe(),
                        actionLabel: AppStrings.addDocumentNow.trSafe(),
                        onAction: () => context.push(
                          AppRoutes.addItem,
                          extra: ItemSubcategory.document,
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                        itemCount: displayed.length,
                        itemBuilder: (context, index) {
                          final item = displayed[index];
                          return ItemSummaryCard(
                            item: item,
                            onTap: () => context.push(
                                AppRoutes.detailForItem(item),
                                extra: item),
                            onEdit: () =>
                                context.push(AppRoutes.addItem, extra: item),
                            onDelete: () =>
                                confirmDeleteTrackedItem(context, item),
                            quickActionLabel: !item.isTerminalStatus &&
                                    item.targetDate != null
                                ? AppStrings.renew.trSafe()
                                : null,
                            onQuickAction: !item.isTerminalStatus &&
                                    item.targetDate != null
                                ? () =>
                                    context.push(AppRoutes.renewal, extra: item)
                                : null,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChip({
    required String label,
    IconData? icon,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      showCheckmark: false,
      avatar: icon != null
          ? Icon(
              icon,
              size: 15,
              color:
                  selected ? AppColors.docAlertColor : AppColors.textSecondary,
            )
          : null,
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.docAlertColor.withValues(alpha: 0.12),
      backgroundColor: context.surfaceColor,
      side: BorderSide(
        color: selected
            ? AppColors.docAlertColor.withValues(alpha: 0.6)
            : context.cardBorderColor,
      ),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? AppColors.docAlertColor : AppColors.textPrimary,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      onSelected: (_) => onSelected(),
    );
  }
}
