import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/utils/validators.dart';
import 'package:date_your_love/core/utils/zodiac_utils.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class DobScreen extends ConsumerStatefulWidget {
  const DobScreen({super.key});

  @override
  ConsumerState<DobScreen> createState() => _DobScreenState();
}

class _DobScreenState extends ConsumerState<DobScreen> {
  late DateTime _selectedDate = ref.read(onboardingDataProvider).dob ??
      DateTime(
        DateTime.now().year - 21,
        DateTime.now().month,
        DateTime.now().day,
      );
  String? _errorText;

  void _onConfirmTap() {
    final error = Validators.dateOfBirth(_selectedDate);
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }
    setState(() => _errorText = null);
    _showConfirmationSheet();
  }

  void _showConfirmationSheet() {
    final age = ZodiacUtils.calculateAge(_selectedDate);
    final zodiac = ZodiacUtils.getZodiacSign(_selectedDate);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 32),
          decoration: BoxDecoration(
            color: AppColors.bg(isDark),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 4,
                width: context.screenWidth * 0.1,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: AppRadius.circular,
                ),
              ),
              AppSpacing.h24,
              Container(
                height: context.screenHeight * 0.07,
                width: context.screenWidth * 0.15,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(zodiac.emoji, style: const TextStyle(fontSize: 34)),
              ),
              AppSpacing.h24,
              AppText(
                title: 'Are you $age years old?',
                fontFamily: AppFonts.frauncesSemiBold,
                fontSize: AppFontSize.heading,
                color: AppColors.textPrimary(isDark),
                textAlign: TextAlign.center,
              ),
              AppSpacing.h10,
              AppText(
                title: 'Check that your age is correct — you won\'t\nbe able to change it later.',
                fontFamily: AppFonts.urbanistReg,
                fontSize: AppFontSize.sm,
                color: AppColors.textPrimary(isDark),
                height: 1.4,
                textAlign: TextAlign.center,
              ),
              AppSpacing.h24,
              StatefulBuilder(
                builder: (context, setSheetState) {
                  var isValidating = false;
                  return AppButton(
                    label: "Validate",
                    isLoading: isValidating,
                    onPressed: () async {
                      if (isValidating) return;
                      setSheetState(() => isValidating = true);
                      await Future<void>.delayed(
                        const Duration(milliseconds: 300),
                      );
                      if (!sheetContext.mounted || !mounted) return;
                      ref
                          .read(onboardingDataProvider.notifier)
                          .updateDob(_selectedDate);
                      Navigator.of(sheetContext).pop();
                      context.push(AppRoutes.gender);
                    },
                  );
                },
              ),
              AppSpacing.h12,
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white),
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.circular,
                    ),
                  ),
                  child: const AppText(
                    title: 'Update',
                    fontFamily: AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.md,
                    color: AppColors.lightTextPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return OnboardingScaffold(
      step: 2,
      totalSteps: 10,
      title: 'When\'s your\nbirthday?',
      subtitle: 'This helps us find age-appropriate matches for you.',
      onBack: () => context.pop(),
      bottomButton: AppButton(label: 'Continue', onPressed: _onConfirmTap),
      child: Column(
        children: [
          AppSpacing.h24,
          Container(
            decoration: BoxDecoration(
              borderRadius: AppRadius.lg,
              border: Border.all(color: AppColors.border(isDark)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
            height: context.screenHeight * 0.28,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CupertinoTheme(
                  data: CupertinoThemeData(
                    brightness: isDark ? Brightness.dark : Brightness.light,
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyle(
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: 18,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                  ),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: _selectedDate,
                    backgroundColor: Colors.transparent,
                    maximumDate: DateTime.now().subtract(
                      const Duration(days: 365 * 18),
                    ),
                    minimumDate: DateTime.now().subtract(
                      const Duration(days: 365 * 100),
                    ),
                    onDateTimeChanged: (value) =>
                        setState(() => _selectedDate = value),
                  ),
                ),
                IgnorePointer(child: Container(height: 40)),
              ],
            ),
          ),
          if (_errorText != null) ...[
            AppSpacing.h12,
            AppText(
              title: _errorText!,
              fontFamily: AppFonts.urbanistMed,
              fontSize: AppFontSize.sm,
              color: AppColors.error,
            ),
          ],
        ],
      ),
    );
  }
}