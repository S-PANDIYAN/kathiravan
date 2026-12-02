import 'package:flutter/material.dart';

import '../../../../core/widgets/feature_module_scaffold.dart';

/// Camera-based early crop disease diagnosis and actionable treatment steps.
class CropDiseasePage extends StatelessWidget {
  const CropDiseasePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeatureModuleScaffold(
      title: 'Crop Disease Check',
      subtitle: 'Offline-capable image crop health & pest assessment module',
    );
  }
}
