import 'package:flutter/material.dart';

import '../../../../core/widgets/feature_module_scaffold.dart';

/// Guided government schemes, crop insurance claims, and deadline tracker.
class SchemesInsurancePage extends StatelessWidget {
  const SchemesInsurancePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeatureModuleScaffold(
      title: 'Schemes & Insurance',
      subtitle: 'Guided eligibility, documents & claim tracking module',
    );
  }
}
