/// Supported app languages for Kathiravan.
enum AppLanguage {
  tamil('ta', 'தமிழ்'),
  english('en', 'English');

  const AppLanguage(this.code, this.displayName);

  final String code;
  final String displayName;
}

/// Core bilingual copy keys used across the application.
abstract final class AppStrings {
  static const String appNameTa = 'கதிரவன்';
  static const String appNameEn = 'Kathiravan';
  static const String taglineTa = 'உங்கள் விவசாய வழிகாட்டி';
  static const String taglineEn = 'Your Trusted Agricultural Voice Companion';
}
