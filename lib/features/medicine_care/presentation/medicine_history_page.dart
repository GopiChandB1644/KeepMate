import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/enums/item_enums.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../shared/widgets/app_bar.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../domain/entities/dose_log_entity.dart';
import '../domain/repositories/medicine_repository.dart';

class MedicineHistoryPage extends StatefulWidget {
  final Future<List<DoseLogEntity>>? historyFuture;

  const MedicineHistoryPage({super.key, this.historyFuture});

  @override
  State<MedicineHistoryPage> createState() => _MedicineHistoryPageState();
}

class _MedicineHistoryPageState extends State<MedicineHistoryPage> {
  String _selectedFilter = 'all'; // all, taken, skipped
  late Future<List<DoseLogEntity>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    _historyFuture = widget.historyFuture ??
        context.read<MedicineRepository>().getAllDoseHistory();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      category: ItemCategory.medicineCare,
      appBar: KeepRemindAppBar(
        title: AppStrings.medicineHistoryTitle.trSafe(),
        subtitle: AppStrings.medicineHistorySub.trSafe(),
        showBack: true,
      ),
      body: FutureBuilder<List<DoseLogEntity>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final history = snapshot.data ?? [];

          if (history.isEmpty) {
            return EmptyStateView(
              icon: Icons.history_rounded,
              title: AppStrings.noDoseRecordsYet.trSafe(),
              description: AppStrings.noDoseRecordsDesc.trSafe(),
            );
          }

          final takenCount =
              history.where((d) => d.status == DoseStatus.taken).length;
          final skippedCount =
              history.where((d) => d.status == DoseStatus.skipped).length;
          final totalActioned = takenCount + skippedCount;
          final adherencePercent = totalActioned > 0
              ? ((takenCount / totalActioned) * 100).round()
              : 100;

          final filtered = history.where((d) {
            if (_selectedFilter == 'taken') {
              return d.status == DoseStatus.taken;
            }
            if (_selectedFilter == 'skipped') {
              return d.status == DoseStatus.skipped;
            }
            return true;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              // Adherence Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.cardBorderColor),
                ),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 68,
                          height: 68,
                          child: CircularProgressIndicator(
                            value: totalActioned > 0
                                ? (takenCount / totalActioned)
                                : 1.0,
                            strokeWidth: 6,
                            backgroundColor: AppColors.cardBorder,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.safeGreen,
                            ),
                          ),
                        ),
                        Text(
                          '$adherencePercent%',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.medicationAdherence.trSafe(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppStrings.dosesTakenSkippedSummary.trSafe({
                              'taken': '$takenCount',
                              'skipped': '$skippedCount',
                            }),
                            style: AppText.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Filter Chips (Wrap prevents horizontal overflow across verbose locales)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _filterChip(
                    'all',
                    AppStrings.allRecordsCount
                        .trSafe({'count': '${history.length}'}),
                  ),
                  _filterChip(
                    'taken',
                    AppStrings.takenCountLabel.trSafe({'count': '$takenCount'}),
                  ),
                  _filterChip(
                    'skipped',
                    AppStrings.skippedCountLabel
                        .trSafe({'count': '$skippedCount'}),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              ...filtered.map((item) => _buildHistoryCard(item)),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChip(String code, String label) {
    final isSel = _selectedFilter == code;
    return ChoiceChip(
      showCheckmark: false,
      label: Text(label),
      selected: isSel,
      selectedColor: AppColors.medicineCareColor.withValues(alpha: 0.12),
      backgroundColor: context.surfaceColor,
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
        color: isSel ? AppColors.medicineCareColor : AppColors.textPrimary,
      ),
      side: BorderSide(
        color: isSel
            ? AppColors.medicineCareColor.withValues(alpha: 0.6)
            : AppColors.cardBorder,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      onSelected: (val) {
        if (val) setState(() => _selectedFilter = code);
      },
    );
  }

  Widget _buildHistoryCard(DoseLogEntity dose) {
    final isTaken = dose.status == DoseStatus.taken;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isTaken
                  ? AppColors.safeGreen.withValues(alpha: 0.1)
                  : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isTaken ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: isTaken ? AppColors.safeGreen : AppColors.textMuted,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dose.medicine.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.dateAtTimeDosage.trSafe({
                    'date': dose.scheduledDate,
                    'time': dose.scheduledTime,
                    'dosage': dose.medicine.dosage,
                  }),
                  style: AppText.bodySmall,
                ),
                if (!isTaken && dose.skipReason != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    AppStrings.reasonPrefix
                        .trSafe({'reason': dose.skipReason!}),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: isTaken
                  ? AppColors.safeGreen.withValues(alpha: 0.12)
                  : Colors.grey.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              isTaken
                  ? AppStrings.taken.trSafe()
                  : AppStrings.skipped.trSafe(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isTaken ? AppColors.safeGreen : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
