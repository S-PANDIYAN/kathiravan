import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'router/app_router.dart';

/// Root widget configuring theme, localization, and navigation routes.
class KathiravanApp extends StatelessWidget {
  const KathiravanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'கதிரவன் - Kathiravan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRouter.languageSelection,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
