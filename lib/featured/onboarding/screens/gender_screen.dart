import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:date_your_love/shared/widgets/selectable_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

enum Gender { man, woman, other }

class GenderScreen extends ConsumerStatefulWidget {
  const GenderScreen({super.key});

  @override
  ConsumerState<GenderScreen> createState() => _GenderScreenState();
}

class _GenderScreenState extends ConsumerState<GenderScreen> {
  static const _options = [
    (Gender.man, 'Man', Icons.male_rounded),
    (Gender.woman, 'Woman', Icons.female_rounded),
    (Gender.other, 'Non-binary', Icons.transgender_rounded),
  ];

  late Gender? _selected = _fromLabel(ref.read(onboardingDataProvider).gender);
  bool _isLoading = false;

  Gender? _fromLabel(String? label) {
    if (label == null) return null;
    for (final option in _options) {
      if (option.$2 == label) return option.$1;
    }
    return null;
  }

  String _labelOf(Gender gender) =>
      _options.firstWhere((o) => o.$1 == gender).$2;

  Future<void> _onContinue() async {
    if (_selected == null || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      ref.read(onboardingDataProvider.notifier).updateGender(_labelOf(_selected!));
      context.push(AppRoutes.interestedIn);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      step: 3,
      totalSteps: 10,
      title: 'How do we\nidentify you?',
      subtitle: 'This will be visible on your profile.',
      onBack: () => context.pop(),
      bottomButton: AppButton(
        label: 'Continue',
        isLoading: _isLoading,
        onPressed: _selected != null ? _onContinue : null,
      ),
      child: Column(
        children: [
          AppSpacing.h24,
          ..._options.map((option) {
            final (value, label, icon) = option;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SelectableCard(
                label: label,
                icon: icon,
                indicator: SelectIndicator.radio,
                selected: _selected == value,
                onTap: () => setState(() => _selected = value),
              ),
            );
          }),
        ],
      ),
    );
  }
}
