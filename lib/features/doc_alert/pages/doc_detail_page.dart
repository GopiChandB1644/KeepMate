import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_routes.dart';
import '../../../core/design_system/app_colors.dart';
import '../../../core/design_system/app_text.dart';
import '../../../core/enums/item_enums.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/widgets/detail_components.dart';
import '../../../shared/widgets/widgets.dart';
import '../../tracked_items/domain/entities/tracked_item_entity.dart';

/// Dedicated detail screen for DocAlert documents (Driving Licence, Vehicle
/// RC/PUC, Passport/Visa, ID cards, and Insurance documents).
class DocDetailPage extends StatelessWidget {
  final TrackedItemEntity item;

  const DocDetailPage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final liveItem = resolveLiveTrackedItem(context, item);
    final docDetails = liveItem.documentDetails;
    final insDetails = liveItem.insuranceDetails;
    final hasMetadata = docDetails != null ||
        insDetails != null ||
        liveItem.issueDate != null;

    return AppScaffold(
      category: ItemCategory.docAlert,
      appBar: KeepRemindAppBar(
        title: liveItem.title,
        subtitle: AppStrings.docDetailsSub.trSafe(),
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
                        liveItem.subcategory.localizedName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.docAlertColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusChip(status: liveItem.status),
                  ],
                ),
                const SizedBox(height: 10),
                Text(liveItem.title, style: AppText.h1),
                if (liveItem.description != null &&
                    liveItem.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(liveItem.description!.trim(), style: AppText.bodyMedium),
                ],
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: AppColors.docAlertColor,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.expiryDateLabel.trSafe(),
                            style: AppText.bodySmall,
                          ),
                          Text(
                            liveItem.targetDate != null
                                ? AppDateUtils.formatDisplay(liveItem.targetDate)
                                : AppStrings.noExpiryLifetime.trSafe(),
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
                            color: AppColors.docAlertColor
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            liveItem.relativeTimeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.docAlertColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          if (hasMetadata) ...[
            const SizedBox(height: 20),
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
                  if (docDetails?.documentNumber != null &&
                      docDetails!.documentNumber!.trim().isNotEmpty)
                    DetailInfoRow(
                      label: AppStrings.documentNumberLabel.trSafe(),
                      value: docDetails.documentNumber!.trim(),
                    ),
                  if (docDetails?.issuingAuthority != null &&
                      docDetails!.issuingAuthority!.trim().isNotEmpty)
                    DetailInfoRow(
                      label: AppStrings.issuingAuthority.trSafe(),
                      value: docDetails.issuingAuthority!.trim(),
                    ),
                  if (liveItem.issueDate != null)
                    DetailInfoRow(
                      label: AppStrings.issueRegDate.trSafe(),
                      value: AppDateUtils.formatDisplay(liveItem.issueDate),
                    ),
                  if (insDetails != null) ...[
                    DetailInfoRow(
                      label: AppStrings.insuranceCompanyLabel.trSafe(),
                      value: insDetails.provider,
                    ),
                    if (insDetails.policyNumber != null)
                      DetailInfoRow(
                        label: AppStrings.policyNumber.trSafe(),
                        value: insDetails.policyNumber!,
                      ),
                    if (insDetails.vehicleNumber != null)
                      DetailInfoRow(
                        label: AppStrings.vehicleRegNoLabel.trSafe(),
                        value: insDetails.vehicleNumber!,
                      ),
                    if (insDetails.premiumAmount != null)
                      DetailInfoRow(
                        label: AppStrings.premiumAmountLabel.trSafe(),
                        value:
                            '₹${insDetails.premiumAmount!.toStringAsFixed(2)}',
                      ),
                  ],
                ],
              ),
            ),
          ],

          // Renew button ONLY while document has an expiry date and is not completed/archived
          if (!liveItem.isTerminalStatus && liveItem.targetDate != null) ...[
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => context.push(AppRoutes.renewal, extra: liveItem),
              icon: const Icon(Icons.autorenew_rounded),
              label: Text(
                AppStrings.renewPolicyDoc.trSafe(),
                textAlign: TextAlign.center,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.docAlertColor,
              ),
            ),
          ],

          const SizedBox(height: 20),
          TrackedItemAttachmentsSection(documents: liveItem.documents),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
