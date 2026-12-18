import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_options_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:date_your_love/shared/widgets/options_state_views.dart';
import 'package:date_your_love/shared/widgets/selectable_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class LookingForScreen extends ConsumerStatefulWidget {
  const LookingForScreen({super.key});

  @override
  ConsumerState<LookingForScreen> createState() => _LookingForScreenState();
}

class _LookingForScreenState extends ConsumerState<LookingForScreen> {
  final Set<int> _selectedIds = {};
  bool _isLoading = false;

  void _toggle(int id) {
    setState(() {
      _selectedIds.contains(id) ? _selectedIds.remove(id) : _selectedIds.add(id);
    });
  }

  Future<void> _onContinue() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      final options = ref.read(onboardingOptionsProvider).value;
      final titles = options?.lookingFor
          .where((item) => _selectedIds.contains(item.id))
          .map((item) => item.title)
          .toList() ??
          <String>[];

      ref.read(onboardingDataProvider.notifier).updateLookingFor(titles);
      context.push(AppRoutes.religionLanguage);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final optionsAsync = ref.watch(onboardingOptionsProvider);

    return OnboardingScaffold(
      step: 5,
      totalSteps: 8,
      title: 'What are you\nlooking for?',
      subtitle: 'Choose the option(s) that suits you best.',
      onBack: () => context.pop(),
      onSkip: () => context.push(AppRoutes.religionLanguage),
      bottomButton: AppButton(
        label: 'Continue',
        isLoading: _isLoading,
        onPressed: _selectedIds.isNotEmpty ? _onContinue : null,
      ),
      child: optionsAsync.when(
        loading: () => const OptionsLoadingView(),
        error: (error, _) => OptionsErrorView(
          error: error,
          onRetry: () => ref.invalidate(onboardingOptionsProvider),
        ),
        data: (options) {
          final items = options.lookingFor;
          return Column(
            children: [
              AppSpacing.h10,
              ...items.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SelectableCard(
                    label: item.title,
                    selected: _selectedIds.contains(item.id),
                    onTap: () => _toggle(item.id),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}