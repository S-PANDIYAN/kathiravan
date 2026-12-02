import 'package:flutter/material.dart';

import '../../features/crop_disease/presentation/pages/crop_disease_page.dart';
import '../../features/daily_tasks/presentation/pages/daily_dashboard_page.dart';
import '../../features/farm_profile/presentation/pages/farm_profile_page.dart';
import '../../features/language_selection/presentation/pages/language_selection_page.dart';
import '../../features/market_prices/presentation/pages/market_prices_page.dart';
import '../../features/schemes_insurance/presentation/pages/schemes_insurance_page.dart';
import '../../features/voice_assistant/presentation/pages/voice_assistant_page.dart';
import '../../features/weather_advisory/presentation/pages/weather_advisory_page.dart';

/// Centralized route names and route generator for Kathiravan.
abstract final class AppRouter {
  static const String languageSelection = '/';
  static const String farmProfile = '/farm-profile';
  static const String dailyDashboard = '/dashboard';
  static const String voiceAssistant = '/voice-assistant';
  static const String cropDisease = '/crop-disease';
  static const String weatherAdvisory = '/weather-advisory';
  static const String marketPrices = '/market-prices';
  static const String schemesInsurance = '/schemes-insurance';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final Widget page = switch (settings.name) {
      languageSelection => const LanguageSelectionPage(),
      farmProfile => const FarmProfilePage(),
      dailyDashboard => const DailyDashboardPage(),
      voiceAssistant => const VoiceAssistantPage(),
      cropDisease => const CropDiseasePage(),
      weatherAdvisory => const WeatherAdvisoryPage(),
      marketPrices => const MarketPricesPage(),
      schemesInsurance => const SchemesInsurancePage(),
      _ => const LanguageSelectionPage(),
    };

    return MaterialPageRoute<void>(
      builder: (_) => page,
      settings: settings,
    );
  }
}
