import 'package:flutter/material.dart';

import '../../../../core/widgets/feature_module_scaffold.dart';

/// Nearby mandi prices and crop selling comparison module.
class MarketPricesPage extends StatelessWidget {
  const MarketPricesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeatureModuleScaffold(
      title: 'Market Prices',
      subtitle: 'Mandi rate comparisons and selling decision module',
    );
  }
}
