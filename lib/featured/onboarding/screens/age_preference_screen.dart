import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AgePreferenceScreen extends ConsumerStatefulWidget {
  const AgePreferenceScreen({super.key});

  @override
  ConsumerState<AgePreferenceScreen> createState() =>
      _AgePreferenceScreenState();
}

class _AgePreferenceScreenState extends ConsumerState<AgePreferenceScreen> {
  static const int _minAllowedAge = 18;
  static const int _maxAllowedAge = 60;

  static const List<(int, int)> _presets = [
    (18, 24),
    (21, 28),
    (25, 35),
    (30, 45),
    (18, 60),
  ];

  late RangeValues _range = _initialRange();
  bool _isLoading = false;

  RangeValues _initialRange() {
    final saved = ref.read(onboardingDataProvider);
    final minVal = (saved.minAge ?? 21).clamp(_minAllowedAge, _maxAllowedAge);
    final maxVal = (saved.maxAge ?? 28).clamp(minVal, _maxAllowedAge);
    return RangeValues(minVal.toDouble(), maxVal.toDouble());
  }

  int get _minAge => _range.start.round();
  int get _maxAge => _range.end.round();
  bool get _isValid => _minAge >= _minAllowedAge && _minAge <= _maxAge;

  Future<void> _onContinue() async {
    if (!_isValid || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      ref.read(onboardingDataProvider.notifier).updateAgePreference(
            minAge: _minAge,
            maxAge: _maxAge,
          );
      context.push(AppRoutes.niceToMeetYou);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return OnboardingScaffold(
      step: 4,
      totalSteps: 10,
      title: 'What\'s your\nage preference?',
      subtitle: 'Choose the age range of people you\'d like to connect with.',
      onBack: () => context.pop(),
      bottomButton: AppButton(
        label: 'Continue',
        isLoading: _isLoading,
        onPressed: _isValid ? _onContinue : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSpacing.h16,
          Container(
            padding: AppPadding.lg,
            decoration: BoxDecoration(
              color: AppColors.card(isDark),
              borderRadius: AppRadius.card,
              border: Border.all(
                color: AppColors.gold.withValues(alpha: isDark ? 0.28 : 0.42),
              ),
              boxShadow: [
                AppColors.softShadow(opacity: isDark ? 0.24 : 0.06, blur: 16),
              ],
            ),
            child: Column(
              children: [
                const AppText(
                  title: 'Preferred Age Range',
                  fontFamily: AppFonts.urbanistSemiBold,
                  fontSize: AppFontSize.xs,
                  color: AppColors.primary,
                ),
                AppSpacing.h10,
                AppText(
                  title: '$_minAge – $_maxAge years',
                  fontFamily: AppFonts.frauncesSemiBold,
                  fontSize: AppFontSize.heading,
                  color: AppColors.textPrimary(isDark),
                ),
                AppSpacing.h20,
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: AppColors.primary,
                    inactiveTrackColor: AppColors.border(isDark),
                    thumbColor: AppColors.primary,
                    overlayColor: AppColors.primary.withValues(alpha: 0.16),
                    trackHeight: 5,
                  ),
                  child: RangeSlider(
                    values: _range,
                    min: _minAllowedAge.toDouble(),
                    max: _maxAllowedAge.toDouble(),
                    divisions: _maxAllowedAge - _minAllowedAge,
                    labels: RangeLabels('$_minAge', '$_maxAge'),
                    onChanged: (values) {
                      final start = values.start.round();
                      final end = values.end.round();
                      setState(() {
                        _range = RangeValues(
                          start.toDouble(),
                          (end < start ? start : end).toDouble(),
                        );
                      });
                    },
                  ),
                ),
                AppSpacing.h8,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _AgeBoundBadge(label: 'Min: $_minAge', isDark: isDark),
                    _AgeBoundBadge(label: 'Max: $_maxAge', isDark: isDark),
                  ],
                ),
              ],
            ),
          ),
          AppSpacing.h24,
          AppText(
            title: 'Quick presets',
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.sm,
            color: AppColors.textSecondary(isDark),
          ),
          AppSpacing.h12,
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _presets.map((preset) {
              final isSelected = _minAge == preset.$1 && _maxAge == preset.$2;
              return GestureDetector(
                onTap: () => setState(() {
                  _range = RangeValues(
                    preset.$1.toDouble(),
                    preset.$2.toDouble(),
                  );
                }),
                child: AnimatedContainer(
                  duration: AppDurations.fast,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: isSelected ? AppColors.primaryGradient : null,
                    color: isSelected ? null : AppColors.surface(isDark),
                    borderRadius: AppRadius.circular,
                    border: Border.all(
                      color: isSelected
                          ? Colors.transparent
                          : AppColors.border(isDark),
                    ),
                  ),
                  child: AppText(
                    title: '${preset.$1} – ${preset.$2}',
                    fontFamily: isSelected
                        ? AppFonts.urbanistBold
                        : AppFonts.urbanistMed,
                    fontSize: AppFontSize.sm,
                    color: isSelected
                        ? AppColors.onPrimary
                        : AppColors.textPrimary(isDark),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _AgeBoundBadge extends StatelessWidget {
  final String label;
  final bool isDark;

  const _AgeBoundBadge({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: AppRadius.circular,
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: AppText(
        title: label,
        fontFamily: AppFonts.urbanistSemiBold,
        fontSize: AppFontSize.xs,
        color: AppColors.textSecondary(isDark),
      ),
    );
  }
}
