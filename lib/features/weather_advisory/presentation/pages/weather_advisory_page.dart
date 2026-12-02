import 'package:flutter/material.dart';

import '../../../../core/widgets/feature_module_scaffold.dart';

/// Actionable weather guidance for irrigation, spraying, and harvest timing.
class WeatherAdvisoryPage extends StatelessWidget {
  const WeatherAdvisoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeatureModuleScaffold(
      title: 'Weather Advisory',
      subtitle: 'Localized weather-driven farming decision guidance module',
    );
  }
}
