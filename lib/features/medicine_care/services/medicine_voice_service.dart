import '../../../core/localization/app_strings.dart';
import '../domain/entities/medicine_entity.dart';

enum MedicineVoiceLanguage {
  english('en-US', 'English', '🇺🇸'),
  telugu('te-IN', 'తెలుగు (Telugu)', '🇮🇳'),
  hindi('hi-IN', 'हिंदी (Hindi)', '🇮🇳'),
  tamil('ta-IN', 'தமிழ் (Tamil)', '🇮🇳'),
  kannada('kn-IN', 'ಕನ್ನಡ (Kannada)', '🇮🇳'),
  malayalam('ml-IN', 'മലയാളം (Malayalam)', '🇮🇳');

  final String locale;
  final String label;
  final String flag;
  const MedicineVoiceLanguage(this.locale, this.label, this.flag);

  static MedicineVoiceLanguage fromLocale(String locale) {
    final code = locale.length >= 2 ? locale.substring(0, 2) : locale;
    return MedicineVoiceLanguage.values.firstWhere(
      (e) => e.locale.startsWith(code),
      orElse: () => MedicineVoiceLanguage.english,
    );
  }
}

class MedicineVoiceService {
  const MedicineVoiceService();

  /// Generates natural spoken reminder text in the selected regional language
  String getReminderSpeechText({
    required String medicineName,
    required String dosage,
    MealInstruction? instruction,
    MedicineVoiceLanguage language = MedicineVoiceLanguage.english,
  }) {
    final meal = instruction ?? MealInstruction.afterFood;

    switch (language) {
      case MedicineVoiceLanguage.telugu:
        final mealText = switch (meal) {
          MealInstruction.beforeFood => 'భోజనానికి ముందు',
          MealInstruction.afterFood => 'భోజనం తర్వాత',
          MealInstruction.withFood => 'ఆహారంతో పాటు',
          MealInstruction.emptyStomach => 'ఖాళీ కడుపుతో',
          MealInstruction.anytime => '',
        };
        return 'మందులు వేసుకునే సమయం అయింది. $medicineName $dosage $mealText వేసుకోండి. దయచేసి డాక్టర్ ప్రిస్క్రిప్షన్ పాటించండి.';

      case MedicineVoiceLanguage.hindi:
        final mealText = switch (meal) {
          MealInstruction.beforeFood => 'खाने से पहले',
          MealInstruction.afterFood => 'खाने के बाद',
          MealInstruction.withFood => 'खाने के साथ',
          MealInstruction.emptyStomach => 'खाली पेट',
          MealInstruction.anytime => '',
        };
        return 'दवाई लेने का समय हो गया है। $medicineName $dosage $mealText लें। कृपया डॉक्टर की सलाह के अनुसार दवाई लें।';

      case MedicineVoiceLanguage.tamil:
        final mealText = switch (meal) {
          MealInstruction.beforeFood => 'உணவுக்கு முன்',
          MealInstruction.afterFood => 'உணவுக்குப் பின்',
          MealInstruction.withFood => 'உணவுடன்',
          MealInstruction.emptyStomach => 'வெறும் வயிற்றில்',
          MealInstruction.anytime => '',
        };
        return 'மருந்து எடுத்துக்கொள்ளும் நேரம். $medicineName $dosage $mealText எடுத்துக்கொள்ளுங்கள். தயவுசெய்து மருத்துவரின் பரிந்துரையைப் பின்பற்றவும்.';

      case MedicineVoiceLanguage.kannada:
        final mealText = switch (meal) {
          MealInstruction.beforeFood => 'ಊಟಕ್ಕೆ ಮೊದಲು',
          MealInstruction.afterFood => 'ಊಟದ ನಂತರ',
          MealInstruction.withFood => 'ಆಹಾರದೊಂದಿಗೆ',
          MealInstruction.emptyStomach => 'ಖಾಲಿ ಹೊಟ್ಟೆಯಲ್ಲಿ',
          MealInstruction.anytime => '',
        };
        return 'ಔಷಧಿ ತೆಗೆದುಕೊಳ್ಳುವ ಸಮಯವಾಗಿದೆ. $medicineName $dosage $mealText ತೆಗೆದುಕೊಳ್ಳಿ. ದಯವಿಟ್ಟು ವೈದ್ಯರ ಸೂಚನೆಯನ್ನು ಪಾಲಿಸಿ.';

      case MedicineVoiceLanguage.malayalam:
        final mealText = switch (meal) {
          MealInstruction.beforeFood => 'ഭക്ഷണത്തിന് മുമ്പ്',
          MealInstruction.afterFood => 'ഭക്ഷണത്തിന് ശേഷം',
          MealInstruction.withFood => 'ഭക്ഷണത്തോടൊപ്പം',
          MealInstruction.emptyStomach => 'വെറും വയറ്റിൽ',
          MealInstruction.anytime => '',
        };
        return 'മരുന്ന് കഴിക്കേണ്ട സമയമായി. $medicineName $dosage $mealText കഴിക്കുക. ദയവായി ഡോക്ടറുടെ നിർദ്ദേശം പാലിക്കുക.';

      case MedicineVoiceLanguage.english:
        final mealText = switch (meal) {
          MealInstruction.beforeFood => 'before food',
          MealInstruction.afterFood => 'after food',
          MealInstruction.withFood => 'with food',
          MealInstruction.emptyStomach => 'on an empty stomach',
          MealInstruction.anytime => '',
        };
        return 'Time for your medicine: $medicineName, $dosage $mealText. Please take according to your prescription.';
    }
  }

  /// Generates respectful, non-accusatory notice for caregivers
  String getCaregiverAlertMessage({
    required String personName,
    required String medicineName,
    required String dosage,
    required String scheduledTime,
    int gracePeriodMinutes = 30,
  }) {
    return AppStrings.caregiverAlertBody.trSafe({
      'person': personName,
      'medicine': medicineName,
      'dosage': dosage,
      'time': scheduledTime,
      'mins': '$gracePeriodMinutes',
    });
  }
}
