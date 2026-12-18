import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:date_your_love/shared/widgets/selectable_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class InterestedInScreen extends ConsumerStatefulWidget {
  const InterestedInScreen({super.key});

  @override
  ConsumerState<InterestedInScreen> createState() => _InterestedInScreenState();
}

class _InterestedInScreenState extends ConsumerState<InterestedInScreen> {
  static const _options = [
    ('Men', Icons.male_rounded),
    ('Women', Icons.female_rounded),
    ('Everyone', Icons.diversity_3_rounded),
  ];

  late final Set<String> _selected =
  Set<String>.from(ref.read(onboardingDataProvider).interestedIn);
  bool _isLoading = false;

  void _toggle(String option) {
    setState(() {
      if (option == 'Everyone') {
        _selected
          ..clear()
          ..add('Everyone');
      } else {
        _selected.remove('Everyone');
        _selected.contains(option) ? _selected.remove(option) : _selected.add(option);
      }
    });
  }

  Future<void> _onContinue() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      ref.read(onboardingDataProvider.notifier).updateInterestedIn(_selected.toList());
      context.push(AppRoutes.agePreference);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      step: 4,
      totalSteps: 10,
      title: 'Who are you\ninterested in?',
      subtitle: 'Select one or more — this shapes who you\'ll see.',
      onBack: () => context.pop(),
      bottomButton: AppButton(
        label: 'Continue',
        isLoading: _isLoading,
        onPressed: _selected.isNotEmpty ? _onContinue : null,
      ),
      child: Column(
        children: [
          AppSpacing.h24,
          ..._options.map((option) {
            final (label, icon) = option;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SelectableCard(
                label: label,
                icon: icon,
                selected: _selected.contains(label),
                onTap: () => _toggle(label),
              ),
            );
          }),
        ],
      ),
    );
  }
}