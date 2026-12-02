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
import '../../call_alert/cubit/call_cubit.dart';
import '../../call_alert/cubit/call_state.dart';
import '../../call_alert/domain/entities/call_reminder_entity.dart';
import '../../call_alert/presentation/widgets/call_reminder_card.dart';
import '../../tracked_items/cubit/items_cubit.dart';
import '../../tracked_items/cubit/items_state.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  ItemCategory? _selectedCategory;
  bool _showUrgentOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  CallState? _safeCallState(BuildContext context) {
    try {
      return context.watch<CallCubit>().state;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final callState = _safeCallState(context);
    final allCalls =
        callState is CallLoaded ? callState.calls : const <CallReminderEntity>[];

    return AppScaffold(
      appBar: KeepRemindAppBar(
        title: AppStrings.search.trSafe(),
        subtitle: AppStrings.searchSubtitle.trSafe(),
        showBack: true,
      ),
      body: BlocBuilder<ItemsCubit, ItemsState>(
        builder: (context, state) {
          final query = _searchController.text.trim().toLowerCase();

          final filtered = _selectedCategory == ItemCategory.callAlert
              ? const <dynamic>[]
              : state.items.where((item) {
                  // 1. Filter by category if selected
                  if (_selectedCategory != null &&
                      item.category != _selectedCategory) {
                    return false;
                  }

                  // 2. Filter by urgent status if toggled
                  if (_showUrgentOnly &&
                      item.status != ItemStatus.dueToday &&
                      item.status != ItemStatus.upcoming &&
                      item.status != ItemStatus.expired) {
                    return false;
                  }

                  // 3. Search query matching across title, subcategory, description, provider, doc number, vehicle
                  if (query.isNotEmpty) {
                    final titleMatch = item.title.toLowerCase().contains(query);
                    final descMatch =
                        item.description?.toLowerCase().contains(query) ??
                            false;
                    final subMatch = item.subcategory.displayName
                            .toLowerCase()
                            .contains(query) ||
                        item.subcategory.localizedName
                            .toLowerCase()
                            .contains(query);
                    final catMatch = item.category.displayName
                            .toLowerCase()
                            .contains(query) ||
                        item.category.localizedName
                            .toLowerCase()
                            .contains(query);
                    final docNumMatch =
                        item.documentNumber?.toLowerCase().contains(query) ??
                            false;
                    final providerMatch =
                        item.providerOrSeller?.toLowerCase().contains(query) ??
                            false;
                    final vehicleMatch =
                        item.vehicleNumber?.toLowerCase().contains(query) ??
                            false;

                    return titleMatch ||
                        descMatch ||
                        subMatch ||
                        catMatch ||
                        docNumMatch ||
                        providerMatch ||
                        vehicleMatch;
                  }

                  return true;
                }).toList();

          final includeCalls = _selectedCategory == null ||
              _selectedCategory == ItemCategory.callAlert;
          final filteredCalls = (!includeCalls || _showUrgentOnly)
              ? const <CallReminderEntity>[]
              : allCalls.where((call) {
                  if (query.isEmpty) return true;
                  return call.contactName.toLowerCase().contains(query) ||
                      call.phoneNumber.toLowerCase().contains(query) ||
                      (call.notes?.toLowerCase().contains(query) ?? false);
                }).toList();

          final totalCount = filtered.length + filteredCalls.length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Input Box
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (val) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: AppStrings.searchHint.trSafe(),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    fillColor: context.surfaceColor,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: context.cardBorderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppColors.primary, width: 2),
                    ),
                  ),
                ),
              ),

              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    _filterChip(
                      label: AppStrings.allItems.trSafe(),
                      isSelected: _selectedCategory == null && !_showUrgentOnly,
                      onTap: () {
                        setState(() {
                          _selectedCategory = null;
                          _showUrgentOnly = false;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: AppStrings.lifePocket.trSafe(),
                      icon: Icons.account_balance_wallet_rounded,
                      color: AppColors.lifePocketColor,
                      isSelected: _selectedCategory == ItemCategory.lifePocket,
                      onTap: () {
                        setState(() {
                          _selectedCategory =
                              _selectedCategory == ItemCategory.lifePocket
                                  ? null
                                  : ItemCategory.lifePocket;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: AppStrings.callAlert.trSafe(),
                      icon: Icons.call_rounded,
                      color: AppColors.callAlertColor,
                      isSelected: _selectedCategory == ItemCategory.callAlert,
                      onTap: () {
                        setState(() {
                          _selectedCategory =
                              _selectedCategory == ItemCategory.callAlert
                                  ? null
                                  : ItemCategory.callAlert;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: AppStrings.docAlert.trSafe(),
                      icon: Icons.shield_rounded,
                      color: AppColors.docAlertColor,
                      isSelected: _selectedCategory == ItemCategory.docAlert,
                      onTap: () {
                        setState(() {
                          _selectedCategory =
                              _selectedCategory == ItemCategory.docAlert
                                  ? null
                                  : ItemCategory.docAlert;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      label: AppStrings.dueSoonUrgent.trSafe(),
                      icon: Icons.priority_high_rounded,
                      color: AppColors.dangerRed,
                      isSelected: _showUrgentOnly,
                      onTap: () {
                        setState(() {
                          _showUrgentOnly = !_showUrgentOnly;
                        });
                      },
                    ),
                  ],
                ),
              ),

              // Results Count Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Text(
                  query.isEmpty
                      ? (_selectedCategory != null || _showUrgentOnly
                          ? (totalCount == 1
                              ? AppStrings.filteredItemSingle
                                  .trSafe({'count': '$totalCount'})
                              : AppStrings.filteredItemsCount
                                  .trSafe({'count': '$totalCount'}))
                          : AppStrings.allTrackedItemsCount
                              .trSafe({'count': '$totalCount'}))
                      : (totalCount == 1
                          ? AppStrings.resultSingleForQuery.trSafe({
                              'count': '$totalCount',
                              'query': query,
                            })
                          : AppStrings.resultsForQuery.trSafe({
                              'count': '$totalCount',
                              'query': query,
                            })),
                  style: AppText.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),

              const Divider(height: 12),

              // Results List or Empty State
              Expanded(
                child: totalCount == 0
                    ? (query.isNotEmpty
                        ? EmptyStateView(
                            icon: Icons.search_off_rounded,
                            title: AppStrings.noMatchesFound.trSafe(),
                            description: AppStrings.noMatchesDesc
                                .trSafe({'query': query}),
                            actionLabel: AppStrings.clearSearch.trSafe(),
                            actionIcon: Icons.clear_rounded,
                            onAction: () {
                              _searchController.clear();
                              setState(() {
                                _selectedCategory = null;
                                _showUrgentOnly = false;
                              });
                            },
                          )
                        : EmptyStateView(
                            icon: Icons.inventory_2_outlined,
                            title: AppStrings.noItemsFilter.trSafe(),
                            description: AppStrings.noItemsFilterDesc.trSafe(),
                            actionLabel: AppStrings.resetFilters.trSafe(),
                            actionIcon: Icons.filter_alt_off_rounded,
                            onAction: () {
                              setState(() {
                                _selectedCategory = null;
                                _showUrgentOnly = false;
                              });
                            },
                          ))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                        itemCount: totalCount,
                        itemBuilder: (context, index) {
                          if (index < filtered.length) {
                            final item = filtered[index];
                            return ItemSummaryCard(
                              item: item,
                              onTap: () => context.push(
                                  AppRoutes.detailForItem(item),
                                  extra: item),
                              onEdit: () =>
                                  context.push(AppRoutes.addItem, extra: item),
                              onDelete: () =>
                                  confirmDeleteTrackedItem(context, item),
                            );
                          }
                          final call = filteredCalls[index - filtered.length];
                          return CallReminderCard(
                            call: call,
                            onTap: () => context.push(
                              AppRoutes.callDetail,
                              extra: call,
                            ),
                            onCallTap: () => triggerDialpadWithFeedback(
                              context,
                              () => context
                                  .read<CallCubit>()
                                  .openDialpadForCall(call),
                              call.phoneNumber,
                            ),
                            onMarkCalled: () =>
                                context.read<CallCubit>().markCalled(call.id),
                            onToggleActive: () => context
                                .read<CallCubit>()
                                .toggleActiveStatus(call.id, !call.isActive),
                            onEdit: () => context.push(
                              AppRoutes.callAdd,
                              extra: call,
                            ),
                            onDelete: () => context
                                .read<CallCubit>()
                                .deleteCallReminder(call.id),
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
    required bool isSelected,
    required VoidCallback onTap,
    IconData? icon,
    Color? color,
  }) {
    final activeColor = color ?? AppColors.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.12)
              : context.surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? activeColor : context.cardBorderColor,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon,
                  size: 16,
                  color: isSelected ? activeColor : AppColors.textMuted),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
