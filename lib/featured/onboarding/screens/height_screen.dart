import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HeightScreen extends ConsumerStatefulWidget {
  const HeightScreen({super.key});

  @override
  ConsumerState<HeightScreen> createState() => _HeightScreenState();
}

class _HeightScreenState extends ConsumerState<HeightScreen> {
  static const int _minCm = 120;
  static const int _maxCm = 220;
  static const double _itemExtent = 52;

  late final List<int> _values =
  List.generate(_maxCm - _minCm + 1, (i) => _minCm + i);
  late int _selectedIndex =
      (ref.read(onboardingDataProvider).heightCm ?? 170) - _minCm;
  late final FixedExtentScrollController _controller =
  FixedExtentScrollController(initialItem: _selectedIndex);
  bool _isLoading = false;

  String _label(int cm) {
    final totalInches = cm / 2.54;
    final feet = (totalInches / 12).floor();
    final inches = (totalInches % 12).round();
    return '$cm cm ($feet\' $inches")';
  }

  Future<void> _onContinue() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      ref.read(onboardingDataProvider.notifier).updateHeight(_values[_selectedIndex]);
      context.push(AppRoutes.lookingFor);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return OnboardingScaffold(
      step: 4,
      totalSteps: 8,
      title: 'How tall are\nyou?',
      subtitle: 'This helps us show more accurate matches.',
      onBack: () => context.pop(),
      bottomButton: AppButton(
        label: 'Continue',
        isLoading: _isLoading,
        onPressed: _onContinue,
      ),
      child: Column(
        children: [
          AppSpacing.h24,
          Container(
            height: context.screenHeight * 0.32,
            decoration: BoxDecoration(
              borderRadius: AppRadius.lg,
              border: Border.all(color: AppColors.border(isDark)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                ListWheelScrollView.useDelegate(
                  controller: _controller,
                  itemExtent: _itemExtent,
                  diameterRatio: 1.6,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (index) =>
                      setState(() => _selectedIndex = index),
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: _values.length,
                    builder: (context, index) {
                      final cm = _values[index];
                      final isSelected = index == _selectedIndex;
                      final distance = (index - _selectedIndex).abs();
                      final opacity = isSelected
                          ? 1.0
                          : distance == 1
                          ? 0.45
                          : 0.22;
                      return Center(
                        child: AppText(
                          title:  _label(cm),
                          fontFamily: isSelected
                              ? AppFonts.urbanistBold
                              : AppFonts.urbanistMed,
                          fontSize: isSelected ? 20 : 17,
                          color: AppColors.textPrimary(isDark)
                              .withValues(alpha: opacity),
                        ),
                      );
                    },
                  ),
                ),
                IgnorePointer(
                  child: Container(
                    height: _itemExtent,
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      border: Border.symmetric(
                        horizontal:
                        BorderSide(color: AppColors.border(isDark), width: 1.2),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}