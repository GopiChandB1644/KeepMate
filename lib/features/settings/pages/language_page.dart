import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/design_system/app_colors.dart';
import '../../../core/design_system/app_text.dart';
import '../../../core/localization/app_languages.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../features/medicine_care/services/native_alarm_bridge.dart';
import '../../../shared/widgets/widgets.dart';

/// Dedicated language selector screen modeled after the reference project's
/// `LanguageScreen` + `LanguageCard`, supporting live switching via
/// `easy_localization` across English, Hindi, Telugu, Tamil, Kannada, Malayalam.
class LanguagePage extends StatefulWidget {
  const LanguagePage({super.key, this.onLanguageApplied});

  final ValueChanged<Locale>? onLanguageApplied;

  @override
  State<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends State<LanguagePage> {
  late String _selectedCode;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final easyLoc = EasyLocalization.of(context);
      _selectedCode =
          easyLoc?.locale.languageCode ??
          Localizations.maybeLocaleOf(context)?.languageCode ??
          'en';
      _initialized = true;
    }
  }

  Future<void> _confirmLanguage() async {
    final model = AppLanguages.byCode(_selectedCode);
    final easyLoc = EasyLocalization.of(context);
    if (easyLoc != null) {
      await context.setLocale(model.locale);
    }
    // Sync native Android notification channels & alarm UI strings for the new locale
    await NativeAlarmBridge().syncAlarmStrings();
    await NotificationService().syncAndroidChannelsLocale();
    widget.onLanguageApplied?.call(model.locale);
    if (!mounted) return;
    showToast(
      context,
      AppStrings.languageUpdated.trSafe(),
      icon: Icons.check_circle_rounded,
      type: ToastType.success,
    );
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(model.locale);
    }
  }

  @override
  Widget build(BuildContext context) {
    final languages = AppLanguages.supportedLanguages;

    return AppScaffold(
      appBar: KeepRemindAppBar(
        title: AppStrings.selectLanguage.trSafe(),
        subtitle: AppStrings.chooseAppLanguage.trSafe(),
        showBack: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              itemCount: languages.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final lang = languages[index];
                final isSelected = lang.languageCode == _selectedCode;
                return _LanguageCard(
                  language: lang,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() => _selectedCode = lang.languageCode);
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('confirm_language_button'),
                  onPressed: _confirmLanguage,
                  icon:
                      const Icon(Icons.check_circle_outline_rounded, size: 20),
                  label: Text(
                    AppStrings.confirmLanguage.trSafe(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  final AppLanguageModel language;
  final bool isSelected;
  final VoidCallback onTap;

  const _LanguageCard({
    required this.language,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.08)
                : context.surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.primary : context.cardBorderColor,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.14)
                      : context.surfaceRaisedColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  language.languageCode.toUpperCase(),
                  style: AppText.bodySmall.copyWith(
                    color: isSelected
                        ? AppColors.primary
                        : context.textSecondaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      language.nativeName,
                      style: AppText.h3.copyWith(
                        fontSize: 16,
                        color: context.textPrimaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      language.languageName,
                      style: AppText.bodySmall.copyWith(
                        color: context.textSecondaryColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : context.textSecondaryColor,
                    width: 1.5,
                  ),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
