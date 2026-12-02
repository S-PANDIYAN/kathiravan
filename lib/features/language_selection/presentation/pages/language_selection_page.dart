import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/agrarian_background.dart';
import '../../../../core/widgets/primary_action_button.dart';
import '../widgets/audio_prompt_bar.dart';
import '../widgets/language_option_card.dart';

/// Entry screen (Stitch Screen 1) for choosing Tamil or English voice guidance.
class LanguageSelectionPage extends StatefulWidget {
  const LanguageSelectionPage({super.key});

  @override
  State<LanguageSelectionPage> createState() => _LanguageSelectionPageState();
}

class _LanguageSelectionPageState extends State<LanguageSelectionPage> {
  AppLanguage _selectedLanguage = AppLanguage.tamil;

  @override
  Widget build(BuildContext context) {
    final String ctaLabel = _selectedLanguage == AppLanguage.tamil
        ? 'தொடரவும் (Continue)'
        : 'Continue in English';

    return Scaffold(
      body: AgrarianBackground(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: AppSpacing.lg),
              const Text(
                AppStrings.appNameTa,
                textAlign: TextAlign.center,
                style: AppTypography.displayTitle,
              ),
              const Text(
                AppStrings.taglineTa,
                textAlign: TextAlign.center,
                style: AppTypography.titleMd,
              ),
              const SizedBox(height: AppSpacing.lg),
              AudioPromptBar(onTap: () {}),
              const SizedBox(height: AppSpacing.md),
              LanguageOptionCard(
                badgeText: 'த',
                title: 'தமிழ் (முதன்மை)',
                subtitle: 'எளிதான குரல் வழி உதவி • Voice First AI',
                isSelected: _selectedLanguage == AppLanguage.tamil,
                onTap: () => setState(() => _selectedLanguage = AppLanguage.tamil),
              ),
              const SizedBox(height: AppSpacing.sm),
              LanguageOptionCard(
                badgeText: 'En',
                title: 'English',
                subtitle: 'ஆங்கிலம் வழிகாட்டல் • Voice & Text Guidance',
                isSelected: _selectedLanguage == AppLanguage.english,
                onTap: () => setState(() => _selectedLanguage = AppLanguage.english),
              ),
              const Spacer(),
              PrimaryActionButton(
                label: ctaLabel,
                onPressed: () => Navigator.pushNamed(context, AppRouter.dailyDashboard),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
