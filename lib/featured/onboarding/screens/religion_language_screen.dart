import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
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


class ReligionLanguageScreen extends ConsumerStatefulWidget {
  const ReligionLanguageScreen({super.key});

  @override
  ConsumerState<ReligionLanguageScreen> createState() =>
      _ReligionLanguageScreenState();
}

class _ReligionLanguageScreenState
    extends ConsumerState<ReligionLanguageScreen> {
  int? _religionId;
  final Set<int> _selectedLanguageIds = {};
  bool _isLoading = false;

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

      final religionTitle = _titleForId(options?.religions ?? const [], _religionId);
      final languageTitles = (options?.languages ?? const [])
          .where((lang) => _selectedLanguageIds.contains(lang.id))
          .map((lang) => lang.title)
          .toList();

      ref.read(onboardingDataProvider.notifier).updateReligionLanguage(
        religion: religionTitle,
        languages: languageTitles,
      );
      context.push(AppRoutes.habits);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final optionsAsync = ref.watch(onboardingOptionsProvider);

    return OnboardingScaffold(
      step: 6,
      totalSteps: 8,
      title: 'A bit more\nabout you',
      subtitle: 'Optional — but it helps us find better matches.',
      onBack: () => context.pop(),
      onSkip: () => context.push(AppRoutes.habits),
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
        data: (options) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSpacing.h24,
              const _SectionLabel('Religion'),
              AppSpacing.h12,
              _ChipCluster(
                options: options.religions,
                isSelected: (id) => _religionId == id,
                onTap: (id) => setState(
                      () => _religionId = _religionId == id ? null : id,
                ),
              ),
              AppSpacing.h32,
              const _SectionLabel('Languages you speak'),
              AppSpacing.h12,
              _ChipCluster(
                options: options.languages,
                isSelected: (id) => _selectedLanguageIds.contains(id),
                onTap: (id) => setState(() {
                  _selectedLanguageIds.contains(id)
                      ? _selectedLanguageIds.remove(id)
                      : _selectedLanguageIds.add(id);
                }),
              ),
              AppSpacing.h24,
            ],
          );
        },
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppText(
      title: text,
      fontFamily: AppFonts.urbanistSemiBold,
      fontSize: AppFontSize.lg,
      color: AppColors.textPrimary(isDark),
    );
  }
}

class _ChipCluster extends StatelessWidget {
  final List<OptionItem> options;
  final bool Function(int) isSelected;
  final void Function(int) onTap;

  const _ChipCluster({
    required this.options,
    required this.isSelected,
    required this.onTap,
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
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((option) {
        final selected = isSelected(option.id);
        return GestureDetector(
          onTap: () => onTap(option.id),
          child: AnimatedContainer(
            duration: AppDurations.fast,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? selectedBg : baseCard,
              borderRadius: AppRadius.circular,
              border: Border.all(
                color: selected ? Colors.transparent : baseBorder,
                width: 1,
              ),
              boxShadow: selected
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
              fontFamily: selected
                  ? AppFonts.urbanistBold
                  : AppFonts.urbanistMed,
              fontSize: AppFontSize.sm,
              color: selected ? selectedText : textColor,
            ),
          ),
        );
      }).toList(),
    );
  }
}