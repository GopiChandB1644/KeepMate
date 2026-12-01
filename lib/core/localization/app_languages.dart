import 'package:flutter/material.dart';

class AppLanguageModel {
  final String languageCode;
  final String countryCode;
  final String languageName;
  final String nativeName;

  const AppLanguageModel({
    required this.languageCode,
    required this.countryCode,
    required this.languageName,
    required this.nativeName,
  });

  Locale get locale => Locale(languageCode);
}

class AppLanguages {
  AppLanguages._();

  static const List<AppLanguageModel> supportedLanguages = [
    AppLanguageModel(
      languageCode: 'en',
      countryCode: 'US',
      languageName: 'English',
      nativeName: 'English',
    ),
    AppLanguageModel(
      languageCode: 'hi',
      countryCode: 'IN',
      languageName: 'हिन्दी (Hindi)',
      nativeName: 'हिन्दी',
    ),
    AppLanguageModel(
      languageCode: 'te',
      countryCode: 'IN',
      languageName: 'తెలుగు (Telugu)',
      nativeName: 'తెలుగు',
    ),
    AppLanguageModel(
      languageCode: 'ta',
      countryCode: 'IN',
      languageName: 'தமிழ் (Tamil)',
      nativeName: 'தமிழ்',
    ),
    AppLanguageModel(
      languageCode: 'kn',
      countryCode: 'IN',
      languageName: 'ಕನ್ನಡ (Kannada)',
      nativeName: 'ಕನ್ನಡ',
    ),
    AppLanguageModel(
      languageCode: 'ml',
      countryCode: 'IN',
      languageName: 'മലയാളം (Malayalam)',
      nativeName: 'മലയാളം',
    ),
  ];

  static List<Locale> get supportedLocales =>
      supportedLanguages.map((l) => l.locale).toList(growable: false);

  static AppLanguageModel byCode(String code) {
    return supportedLanguages.firstWhere(
      (l) => l.languageCode.toLowerCase() == code.toLowerCase(),
      orElse: () => supportedLanguages.first,
    );
  }
}
