import 'package:flutter/material.dart';

import '../../../../core/widgets/feature_module_scaffold.dart';

/// Daily tasks dashboard: prioritized farming actions, reminders & tracking.
class DailyDashboardPage extends StatelessWidget {
  const DailyDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeatureModuleScaffold(
      title: 'Daily Farming Guide',
      subtitle: 'Personalized daily tasks, reminders & unified hub module',
    );
  }
}
