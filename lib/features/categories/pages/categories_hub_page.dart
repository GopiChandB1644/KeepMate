import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_routes.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/enums/item_enums.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../call_alert/cubit/call_cubit.dart';
import '../../call_alert/cubit/call_state.dart';
import '../../tracked_items/cubit/items_cubit.dart';
import '../../tracked_items/cubit/items_state.dart';

class CategoriesHubPage extends StatelessWidget {
  const CategoriesHubPage({super.key});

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
    final callAlertCount = callState is CallLoaded ? callState.calls.length : 0;
    return AppScaffold(
      appBar: KeepRemindAppBar(
        title: AppStrings.categories.trSafe(),
        subtitle: AppStrings.categoriesSubtitle.trSafe(),
        showBack: true,
      ),
      body: BlocBuilder<ItemsCubit, ItemsState>(
        builder: (context, state) {
          final lifePocketCount = state.items
              .where((e) => e.category == ItemCategory.lifePocket)
              .length;
          final docAlertCount = state.items
              .where((e) => e.category == ItemCategory.docAlert)
              .length;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(AppStrings.chooseCategory.trSafe(), style: AppText.h2),
              const SizedBox(height: 6),
              Text(
                AppStrings.categoriesDesc.trSafe(),
                style: AppText.bodyMedium,
              ),
              const SizedBox(height: 24),
              _CategoryCard(
                title: AppStrings.lifePocket.trSafe(),
                subtitle: AppStrings.lifePocketCardDesc.trSafe(),
                count: lifePocketCount,
                color: AppColors.lifePocketColor,
                icon: Icons.account_balance_wallet_rounded,
                onTap: () => context.push(AppRoutes.lifePocket),
              ),
              const SizedBox(height: 16),
              _CategoryCard(
                title: AppStrings.callAlert.trSafe(),
                subtitle: AppStrings.callAlertCardDesc.trSafe(),
                count: callAlertCount,
                color: AppColors.callAlertColor,
                icon: Icons.call_rounded,
                onTap: () => context.push(AppRoutes.callAlert),
              ),
              const SizedBox(height: 16),
              _CategoryCard(
                title: AppStrings.docAlert.trSafe(),
                subtitle: AppStrings.docAlertCardDesc.trSafe(),
                count: docAlertCount,
                color: AppColors.docAlertColor,
                icon: Icons.shield_rounded,
                onTap: () => context.push(AppRoutes.docAlert),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final int count;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.title,
    required this.subtitle,
    required this.count,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            title,
                            style: AppText.h2,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              AppStrings.countItemsLabel
                                  .trSafe({'count': '$count'}),
                              style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(subtitle, style: AppText.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.chevron_right_rounded, color: Colors.grey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
