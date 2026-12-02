import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_routes.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/enums/item_enums.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/widgets/detail_components.dart';
import '../../../../shared/widgets/widgets.dart';
import '../cubit/items_cubit.dart';
import '../domain/entities/tracked_item_entity.dart';

class ItemDetailPage extends StatelessWidget {
  final TrackedItemEntity item;

  const ItemDetailPage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final liveItem = resolveLiveTrackedItem(context, item);
    final sub = liveItem.subcategory;
    final hasDetails = liveItem.billDetails != null ||
        liveItem.insuranceDetails != null ||
        liveItem.groceryDetails != null ||
        liveItem.warrantyDetails != null ||
        liveItem.subscriptionDetails != null ||
        liveItem.purchaseDetails != null ||
        liveItem.documentDetails != null;

    return AppScaffold(
      category: liveItem.category,
      appBar: KeepRemindAppBar(
        title: liveItem.title,
        subtitle: AppStrings.typeDetailsSub.trSafe({'type': sub.localizedName}),
        showBack: true,
        actions: [
          CircleIconButton(
            icon: Icons.edit_outlined,
            size: 38,
            tooltip: AppStrings.editDetails.trSafe(),
            onTap: () => context.push(AppRoutes.addItem, extra: liveItem),
          ),
          const SizedBox(width: 8),
          CircleIconButton(
            icon: Icons.delete_outline_rounded,
            size: 38,
            iconColor: AppColors.dangerRed,
            tooltip: AppStrings.delete.trSafe(),
            onTap: () => confirmDeleteTrackedItem(
              context,
              liveItem,
              popOnDelete: true,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Header Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.cardBorderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        sub.localizedName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusChip(status: liveItem.status),
                  ],
                ),
                const SizedBox(height: 10),
                Text(liveItem.title, style: AppText.h1),
                if (liveItem.description != null &&
                    liveItem.description!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(liveItem.description!, style: AppText.bodyMedium),
                ],
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.alarm_rounded,
                        color: AppColors.warningOrange, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sub == ItemSubcategory.bill
                                ? AppStrings.dueDateLabel.trSafe()
                                : AppStrings.expiryDateLabel.trSafe(),
                            style: AppText.bodySmall,
                          ),
                          Text(
                            liveItem.targetDate != null
                                ? AppDateUtils.formatDisplay(
                                    liveItem.targetDate)
                                : (sub == ItemSubcategory.document
                                    ? AppStrings.noExpiryLifetime.trSafe()
                                    : AppStrings.noDateSet.trSafe()),
                            style: AppText.h3,
                          ),
                        ],
                      ),
                    ),
                    if (liveItem.targetDate != null) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            liveItem.relativeTimeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Category-Specific Details Card
          if (hasDetails) ...[
            Text(AppStrings.detailsLabel.trSafe(), style: AppText.label),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.cardBorderColor),
              ),
              child: Column(
                children: [
                  if (liveItem.billDetails != null) ...[
                    DetailInfoRow(
                      label: AppStrings.providerLabel.trSafe(),
                      value: liveItem.billDetails!.providerName,
                    ),
                    if (liveItem.billDetails!.accountNumber != null)
                      DetailInfoRow(
                        label: AppStrings.accountNoLabel.trSafe(),
                        value: liveItem.billDetails!.accountNumber!,
                      ),
                    if (liveItem.billDetails!.amount != null)
                      DetailInfoRow(
                        label: AppStrings.amountDueLabel.trSafe(),
                        value:
                            '₹${liveItem.billDetails!.amount!.toStringAsFixed(2)}',
                      ),
                    DetailInfoRow(
                      label: AppStrings.paymentStatusLabel.trSafe(),
                      value: liveItem.billDetails!.paymentStatus.toLowerCase() ==
                              'paid'
                          ? AppStrings.paymentStatusPaid.trSafe()
                          : AppStrings.pending.trSafe(),
                    ),
                  ],
                  if (liveItem.insuranceDetails != null) ...[
                    DetailInfoRow(
                      label: AppStrings.insuranceCompanyLabel.trSafe(),
                      value: liveItem.insuranceDetails!.provider,
                    ),
                    if (liveItem.insuranceDetails!.policyNumber != null)
                      DetailInfoRow(
                        label: AppStrings.policyNumber.trSafe(),
                        value: liveItem.insuranceDetails!.policyNumber!,
                      ),
                    if (liveItem.insuranceDetails!.vehicleNumber != null)
                      DetailInfoRow(
                        label: AppStrings.vehicleRegNoLabel.trSafe(),
                        value: liveItem.insuranceDetails!.vehicleNumber!,
                      ),
                    if (liveItem.insuranceDetails!.premiumAmount != null)
                      DetailInfoRow(
                        label: AppStrings.premiumAmountLabel.trSafe(),
                        value:
                            '₹${liveItem.insuranceDetails!.premiumAmount!.toStringAsFixed(2)}',
                      ),
                  ],
                  if (liveItem.groceryDetails != null) ...[
                    DetailInfoRow(
                      label: AppStrings.storageLocation.trSafe(),
                      value: StorageLocation.fromCode(
                              liveItem.groceryDetails!.storageLocation)
                          .localizedLabel,
                    ),
                    DetailInfoRow(
                      label: AppStrings.quantityRemainingLabel.trSafe(),
                      value:
                          '${liveItem.groceryDetails!.quantityRemaining} ${liveItem.groceryDetails!.quantityUnit == 'units' ? AppStrings.unitUnits.trSafe() : liveItem.groceryDetails!.quantityUnit}',
                    ),
                    if (liveItem.groceryDetails!.batchNumber != null)
                      DetailInfoRow(
                        label: AppStrings.batchNumberLabel.trSafe(),
                        value: liveItem.groceryDetails!.batchNumber!,
                      ),
                  ],
                  if (liveItem.warrantyDetails != null) ...[
                    if (liveItem.warrantyDetails!.seller != null)
                      DetailInfoRow(
                        label: AppStrings.storeSellerLabel.trSafe(),
                        value: liveItem.warrantyDetails!.seller!,
                      ),
                    if (liveItem.warrantyDetails!.purchaseAmount != null)
                      DetailInfoRow(
                        label: AppStrings.purchasePriceLabel.trSafe(),
                        value:
                            '₹${liveItem.warrantyDetails!.purchaseAmount!.toStringAsFixed(2)}',
                      ),
                  ],
                  if (liveItem.subscriptionDetails != null) ...[
                    DetailInfoRow(
                      label: AppStrings.billingCycleLabel.trSafe(),
                      value: _localizedBillingCycle(
                          liveItem.subscriptionDetails!.billingCycle),
                    ),
                    if (liveItem.subscriptionDetails!.amount != null)
                      DetailInfoRow(
                        label: AppStrings.priceLabel.trSafe(),
                        value:
                            '₹${liveItem.subscriptionDetails!.amount!.toStringAsFixed(2)}',
                      ),
                  ],
                  if (liveItem.purchaseDetails != null) ...[
                    if (liveItem.purchaseDetails!.seller != null)
                      DetailInfoRow(
                        label: AppStrings.storeSellerLabel.trSafe(),
                        value: liveItem.purchaseDetails!.seller!,
                      ),
                    if (liveItem.purchaseDetails!.purchaseAmount != null)
                      DetailInfoRow(
                        label: AppStrings.purchasePriceLabel.trSafe(),
                        value:
                            '₹${liveItem.purchaseDetails!.purchaseAmount!.toStringAsFixed(2)}',
                      ),
                  ],
                  if (liveItem.documentDetails != null) ...[
                    if (liveItem.documentDetails!.documentNumber != null)
                      DetailInfoRow(
                        label: AppStrings.documentNumberLabel.trSafe(),
                        value: liveItem.documentDetails!.documentNumber!,
                      ),
                    if (liveItem.documentDetails!.issuingAuthority != null)
                      DetailInfoRow(
                        label: AppStrings.issuingAuthority.trSafe(),
                        value: liveItem.documentDetails!.issuingAuthority!,
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Quick Action Buttons ONLY when item is NOT completed/archived/consumed/discarded
          if (!liveItem.isTerminalStatus) ...[
            if (sub == ItemSubcategory.bill) ...[
              ElevatedButton.icon(
                onPressed: () {
                  context.read<ItemsCubit>().markPaid(liveItem.id);
                  context.pop();
                },
                icon: const Icon(Icons.check_circle_rounded),
                label: Text(AppStrings.markAsPaid.trSafe()),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.safeGreen),
              ),
              const SizedBox(height: 12),
            ],
            if (sub == ItemSubcategory.grocery) ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        context.read<ItemsCubit>().markConsumed(liveItem.id);
                        context.pop();
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: Text(
                        AppStrings.usedConsumed.trSafe(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.safeGreen),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        context.read<ItemsCubit>().markDiscarded(liveItem.id);
                        context.pop();
                      },
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: Text(
                        AppStrings.discarded.trSafe(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (liveItem.targetDate != null &&
                (sub == ItemSubcategory.insurance ||
                    sub == ItemSubcategory.warranty ||
                    sub == ItemSubcategory.document)) ...[
              ElevatedButton.icon(
                onPressed: () =>
                    context.push(AppRoutes.renewal, extra: liveItem),
                icon: const Icon(Icons.autorenew_rounded),
                label: Text(
                  AppStrings.renewPolicyDoc.trSafe(),
                  textAlign: TextAlign.center,
                ),
                style:
                    ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              ),
              const SizedBox(height: 20),
            ],
          ],

          TrackedItemAttachmentsSection(documents: liveItem.documents),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  String _localizedBillingCycle(String cycle) {
    switch (cycle.toLowerCase()) {
      case 'monthly':
        return AppStrings.billingCycleMonthly.trSafe();
      case 'yearly':
        return AppStrings.billingCycleYearly.trSafe();
      case 'weekly':
        return AppStrings.billingCycleWeekly.trSafe();
      case 'quarterly':
        return AppStrings.billingCycleQuarterly.trSafe();
      default:
        return cycle;
    }
  }
}
