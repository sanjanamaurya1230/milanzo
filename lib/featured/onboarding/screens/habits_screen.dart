import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/onboarding/models/onboarding_options.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_options_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:date_your_love/shared/widgets/options_state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  final Map<String, int?> _answers = {
    'Smoking': null,
    'Drinking': null,
    'Workout': null,
    'Diet': null,
  };
  bool _isLoading = false;

  static const Map<String, IconData> _iconFor = {
    'Smoking': Icons.smoking_rooms_rounded,
    'Drinking': Icons.local_bar_rounded,
    'Workout': Icons.fitness_center_rounded,
    'Diet': Icons.restaurant_rounded,
  };

  List<OptionItem> _optionsFor(String habit, OnboardingOptions data) {
    switch (habit) {
      case 'Smoking':
        return data.smoking;
      case 'Drinking':
        return data.drinking;
      case 'Workout':
        return data.workout;
      case 'Diet':
        return data.diet;
      default:
        return const [];
    }
  }

  String? _titleForId(List<OptionItem> list, int? id) {
    if (id == null) return null;
    final match = list.where((o) => o.id == id);
    return match.isNotEmpty ? match.first.title : null;
  }

  Future<void> _onContinue() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      final options = ref.read(onboardingOptionsProvider).value;

      ref.read(onboardingDataProvider.notifier).updateHabits(
        smoking: _titleForId(options?.smoking ?? const [], _answers['Smoking']),
        drinking: _titleForId(options?.drinking ?? const [], _answers['Drinking']),
        workout: _titleForId(options?.workout ?? const [], _answers['Workout']),
        diet: _titleForId(options?.diet ?? const [], _answers['Diet']),
      );
      context.push(AppRoutes.photos);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final optionsAsync = ref.watch(onboardingOptionsProvider);

    return OnboardingScaffold(
      step: 7,
      totalSteps: 8,
      title: 'Your lifestyle',
      subtitle: 'A quick snapshot of your everyday habits.',
      onBack: () => context.pop(),
      onSkip: () => context.push(AppRoutes.photos),
      bottomButton: AppButton(
        label: 'Continue',
        isLoading: _isLoading,
        onPressed: _onContinue,
      ),
      child: optionsAsync.when(
        loading: () => const OptionsLoadingView(),
        error: (error, _) => OptionsErrorView(
          error: error,
          onRetry: () => ref.invalidate(onboardingOptionsProvider),
        ),
        data: (data) {
          return Column(
            children: [
              AppSpacing.h24,
              ..._answers.keys.map((habit) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: _HabitBlock(
                    title: habit,
                    icon: _iconFor[habit]!,
                    options: _optionsFor(habit, data),
                    selectedId: _answers[habit],
                    onSelect: (id) => setState(() => _answers[habit] = id),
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

class _HabitBlock extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<OptionItem> options;
  final int? selectedId;
  final void Function(int) onSelect;

  const _HabitBlock({
    required this.title,
    required this.icon,
    required this.options,
    required this.selectedId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedBg = isDark ? Colors.white : AppColors.plum;
    final selectedText = isDark ? AppColors.plum : Colors.white;
    final baseCard = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final baseBorder = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textColor =
    isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: AppSizes.iconMd, color: AppColors.violet),
            AppSpacing.w8,
            AppText(
              title: title,
              fontFamily: AppFonts.urbanistSemiBold,
              fontSize: AppFontSize.md,
              color: AppColors.textPrimary(isDark),
            ),
          ],
        ),
        AppSpacing.h10,
        Row(
          children: options.map((option) {
            final isSelected = selectedId == option.id;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: option != options.last ? 8 : 0),
                child: GestureDetector(
                  onTap: () => onSelect(option.id),
                  child: AnimatedContainer(
                    duration: AppDurations.fast,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? selectedBg : baseCard,
                      borderRadius: AppRadius.circular,
                      border: Border.all(
                        color: isSelected ? Colors.transparent : baseBorder,
                        width: 1,
                      ),
                      boxShadow: isSelected
                          ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ]
                          : null,
                    ),
                    child: AppText(
                      title: option.title,
                      fontFamily: isSelected
                          ? AppFonts.urbanistBold
                          : AppFonts.urbanistMed,
                      fontSize: AppFontSize.sm,
                      color: isSelected ? selectedText : textColor,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}