import 'package:flutter/material.dart';

import '../../../../core/widgets/feature_module_scaffold.dart';

/// Farm profile setup: land details, crop type, sowing date, and growth stage.
class FarmProfilePage extends StatelessWidget {
  const FarmProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeatureModuleScaffold(
      title: 'Farm Profile',
      subtitle: 'Individual farm, crop type, sowing date & stage module',
    );
  }
}
