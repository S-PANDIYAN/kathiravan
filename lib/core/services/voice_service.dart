import '../constants/app_strings.dart';

/// Contract for regional-language text-to-speech and speech-to-text services.
abstract interface class VoiceService {
  Future<void> speak(String text, {required AppLanguage language});
  Future<void> stop();
}
