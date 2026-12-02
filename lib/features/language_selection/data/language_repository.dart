import '../../../core/constants/app_strings.dart';

/// Persists and retrieves the farmer's preferred app language offline.
class LanguageRepository {
  AppLanguage _selectedLanguage = AppLanguage.tamil;

  AppLanguage get selectedLanguage => _selectedLanguage;

  void setLanguage(AppLanguage language) {
    _selectedLanguage = language;
  }
}
