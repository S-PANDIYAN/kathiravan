import 'package:flutter/material.dart';

import '../../../../core/widgets/feature_module_scaffold.dart';

/// Regional-language voice AI companion for hands-free agricultural Q&A.
class VoiceAssistantPage extends StatelessWidget {
  const VoiceAssistantPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeatureModuleScaffold(
      title: 'Voice Assistant',
      subtitle: 'Tamil & regional voice-first AI guidance module',
    );
  }
}
