import 'package:flutter/material.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../shared/widgets/widgets.dart';

/// In-app FAQ & Guide explaining what KeepRemind is for, how each category
/// works, and answers to common user questions.
class FaqPage extends StatelessWidget {
  const FaqPage({super.key});

  @override
  Widget build(BuildContext context) {
    final categories = [
      _CategoryGuideData(
        title: AppStrings.lifePocket.trSafe(),
        subtitle: AppStrings.catLifePocketDesc.trSafe(),
        purpose: AppStrings.faqLifePocketPurpose.trSafe(),
        howItWorks: AppStrings.faqLifePocketHow.trSafe(),
        icon: Icons.account_balance_wallet_rounded,
        color: AppColors.lifePocketColor,
      ),
      _CategoryGuideData(
        title: AppStrings.callAlert.trSafe(),
        subtitle: AppStrings.catCallAlertDesc.trSafe(),
        purpose: AppStrings.faqCallAlertPurpose.trSafe(),
        howItWorks: AppStrings.faqCallAlertHow.trSafe(),
        icon: Icons.call_rounded,
        color: AppColors.callAlertColor,
      ),
      _CategoryGuideData(
        title: AppStrings.docAlert.trSafe(),
        subtitle: AppStrings.catDocAlertDesc.trSafe(),
        purpose: AppStrings.faqDocAlertPurpose.trSafe(),
        howItWorks: AppStrings.faqDocAlertHow.trSafe(),
        icon: Icons.shield_rounded,
        color: AppColors.docAlertColor,
      ),
      _CategoryGuideData(
        title: AppStrings.medicineCare.trSafe(),
        subtitle: AppStrings.catMedicineCareDesc.trSafe(),
        purpose: AppStrings.faqMedicineCarePurpose.trSafe(),
        howItWorks: AppStrings.faqMedicineCareHow.trSafe(),
        icon: Icons.medication_rounded,
        color: AppColors.medicineCareColor,
      ),
      _CategoryGuideData(
        title: AppStrings.documentVault.trSafe(),
        subtitle: AppStrings.secureLocalStorage.trSafe(),
        purpose: AppStrings.faqVaultPurpose.trSafe(),
        howItWorks: AppStrings.faqVaultHow.trSafe(),
        icon: Icons.folder_shared_rounded,
        color: AppColors.vaultColor,
      ),
    ];

    final faqs = [
      (q: AppStrings.faqQ1.trSafe(), a: AppStrings.faqA1.trSafe()),
      (q: AppStrings.faqQ2.trSafe(), a: AppStrings.faqA2.trSafe()),
      (q: AppStrings.faqQ3.trSafe(), a: AppStrings.faqA3.trSafe()),
      (q: AppStrings.faqQ4.trSafe(), a: AppStrings.faqA4.trSafe()),
    ];

    return AppScaffold(
      appBar: KeepRemindAppBar(
        title: AppStrings.faqTitle.trSafe(),
        subtitle: AppStrings.faqHeaderSubtitle.trSafe(),
        showBack: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          _HeroOverviewCard(),
          const SizedBox(height: 22),
          Text(
            AppStrings.faqCategoriesHeading.trSafe(),
            style: AppText.h3.copyWith(
              fontSize: 16,
              color: context.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < categories.length; i++) ...[
            _CategoryGuideCard(data: categories[i]),
            if (i < categories.length - 1) const SizedBox(height: 12),
          ],
          const SizedBox(height: 24),
          Text(
            AppStrings.faqCommonQuestionsHeading.trSafe(),
            style: AppText.h3.copyWith(
              fontSize: 16,
              color: context.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < faqs.length; i++) ...[
            _FaqQuestionTile(
              tileKey: Key('faq_question_$i'),
              question: faqs[i].q,
              answer: faqs[i].a,
              initiallyExpanded: i == 0,
            ),
            if (i < faqs.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _HeroOverviewCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF1E3A8A), Color(0xFF0F172A)]
              : const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: isDark ? 0.5 : 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppStrings.faqHeroTitle.trSafe(),
                  style: AppText.h3.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            AppStrings.faqHeroDesc.trSafe(),
            style: AppText.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryGuideData {
  const _CategoryGuideData({
    required this.title,
    required this.subtitle,
    required this.purpose,
    required this.howItWorks,
    required this.icon,
    required this.color,
  });

  final String title;
  final String subtitle;
  final String purpose;
  final String howItWorks;
  final IconData icon;
  final Color color;
}

class _CategoryGuideCard extends StatelessWidget {
  const _CategoryGuideCard({required this.data});

  final _CategoryGuideData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: data.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(data.icon, color: data.color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      style: AppText.h3.copyWith(
                        fontSize: 16,
                        color: context.textPrimaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data.subtitle,
                      style: AppText.bodySmall.copyWith(
                        color: data.color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _GuideDetailRow(
            label: AppStrings.faqPurposeLabel.trSafe(),
            text: data.purpose,
            accentColor: data.color,
            icon: Icons.flag_outlined,
          ),
          const SizedBox(height: 10),
          _GuideDetailRow(
            label: AppStrings.faqHowItWorksLabel.trSafe(),
            text: data.howItWorks,
            accentColor: AppColors.primary,
            icon: Icons.settings_suggest_outlined,
          ),
        ],
      ),
    );
  }
}

class _GuideDetailRow extends StatelessWidget {
  const _GuideDetailRow({
    required this.label,
    required this.text,
    required this.accentColor,
    required this.icon,
  });

  final String label;
  final String text;
  final Color accentColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surfaceSubtleColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.cardBorderSubtleColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: AppText.label.copyWith(
                    fontSize: 12,
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: AppText.bodySmall.copyWith(
              color: context.textSecondaryColor,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqQuestionTile extends StatelessWidget {
  const _FaqQuestionTile({
    required this.tileKey,
    required this.question,
    required this.answer,
    this.initiallyExpanded = false,
  });

  final Key tileKey;
  final String question;
  final String answer;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: context.cardBorderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: tileKey,
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Icon(
            Icons.help_outline_rounded,
            color: AppColors.primary,
            size: 20,
          ),
          title: Text(
            question,
            style: AppText.bodyMedium.copyWith(
              color: context.textPrimaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                answer,
                style: AppText.bodySmall.copyWith(
                  color: context.textSecondaryColor,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
