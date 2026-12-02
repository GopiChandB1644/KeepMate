import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_routes.dart';
import '../../../core/design_system/app_colors.dart';
import '../../../core/design_system/app_text.dart';
import '../../../core/enums/item_enums.dart';
import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/call_cubit.dart';
import '../cubit/call_state.dart';
import '../domain/entities/call_reminder_entity.dart';
import 'widgets/call_reminder_card.dart';

class CallAlertPage extends StatefulWidget {
  const CallAlertPage({super.key});

  @override
  State<CallAlertPage> createState() => _CallAlertPageState();
}

class _CallAlertPageState extends State<CallAlertPage> {
  String _selectedFilter = 'all'; // 'all' | 'daily' | 'one_time'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<CallCubit>().state;
      if (state is CallInitial) {
        context.read<CallCubit>().loadCalls();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      category: ItemCategory.callAlert,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.call_rounded,
                    color: AppColors.callAlertColor, size: 22),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    AppStrings.callAlert.trSafe(),
                    style: AppText.h2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(
              AppStrings.callAlertSub.trSafe(),
              style: AppText.bodySmall.copyWith(
                color: context.textSecondaryColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'call_alert_fab',
        onPressed: () => context.push(AppRoutes.callAdd),
        backgroundColor: AppColors.callAlertColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_call),
        label: Text(AppStrings.addCallAlert.trSafe()),
      ),
      body: BlocBuilder<CallCubit, CallState>(
        builder: (context, state) {
          if (state is CallLoading || state is CallInitial) {
            return const Center(child: CircularProgressIndicator());
          }

          final calls =
              state is CallLoaded ? state.calls : const <CallReminderEntity>[];

          final filtered = calls.where((c) {
            if (_selectedFilter == 'daily') return c.isDaily;
            if (_selectedFilter == 'one_time') return c.isOneTime;
            if (_selectedFilter == 'completed') {
              return c.isCompleted || !c.isActive;
            }
            return true;
          }).toList();

          final dailyCount = calls.where((c) => c.isDaily).length;
          final oneTimeCount = calls.where((c) => c.isOneTime).length;
          final completedCount =
              calls.where((c) => c.isCompleted || !c.isActive).length;

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(
                        AppStrings.allCount
                            .trSafe({'count': '${calls.length}'}),
                      ),
                      selected: _selectedFilter == 'all',
                      selectedColor:
                          AppColors.callAlertColor.withValues(alpha: 0.16),
                      onSelected: (_) =>
                          setState(() => _selectedFilter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(
                        AppStrings.countDailyCalls
                            .trSafe({'count': '$dailyCount'}),
                      ),
                      selected: _selectedFilter == 'daily',
                      selectedColor:
                          AppColors.callAlertColor.withValues(alpha: 0.16),
                      onSelected: (_) =>
                          setState(() => _selectedFilter = 'daily'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(
                        AppStrings.countOneTimeCalls
                            .trSafe({'count': '$oneTimeCount'}),
                      ),
                      selected: _selectedFilter == 'one_time',
                      selectedColor:
                          AppColors.callAlertColor.withValues(alpha: 0.16),
                      onSelected: (_) =>
                          setState(() => _selectedFilter = 'one_time'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(
                        AppStrings.countCompletedCalls
                            .trSafe({'count': '$completedCount'}),
                      ),
                      selected: _selectedFilter == 'completed',
                      selectedColor:
                          AppColors.callAlertColor.withValues(alpha: 0.16),
                      onSelected: (_) =>
                          setState(() => _selectedFilter = 'completed'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: EmptyStateView(
                          icon: Icons.call_rounded,
                          title: calls.isEmpty
                              ? AppStrings.noCallAlertsTitle.trSafe()
                              : AppStrings.noMatchingCallsTitle.trSafe(),
                          description: calls.isEmpty
                              ? AppStrings.noCallAlertsDesc.trSafe()
                              : AppStrings.noMatchingCallsDesc.trSafe(),
                          actionLabel: AppStrings.addCallAlert.trSafe(),
                          actionIcon: Icons.add_call,
                          onAction: () => context.push(AppRoutes.callAdd),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final call = filtered[index];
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
}
