import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/utils/validators.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/textfield/app_textfield.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class FirstNameScreen extends ConsumerStatefulWidget {
  const FirstNameScreen({super.key});

  @override
  ConsumerState<FirstNameScreen> createState() => _FirstNameScreenState();
}

class _FirstNameScreenState extends ConsumerState<FirstNameScreen> {
  static const int _bioMaxLength = 150;
  static const List<(String, String)> _sparkPrompts = [
    ('☕', 'Coffee enthusiast, always up for a new brew spot'),
    ('🏔️', 'Weekend hiker chasing the next great view'),
    ('🎬', 'Can quote way too many movies word for word'),
    ('🎵', 'Playlist always has room for one more song'),
  ];

  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: ref.read(onboardingDataProvider).firstName,
  );
  late final _bioController = TextEditingController(
    text: ref.read(onboardingDataProvider).about,
  );

  bool _isValid = false;
  bool _isLoading = false;
  int _bioLength = 0;

  @override
  void initState() {
    super.initState();
    _bioLength = _bioController.text.length;
    _isValid = _computeValid();
    _bioController.addListener(() {
      setState(() {
        _bioLength = _bioController.text.length;
        _isValid = _computeValid();
      });
    });
  }

  bool _computeValid() {
    final nameValid = Validators.name(_nameController.text) == null;
    final aboutValid = _bioController.text.trim().isNotEmpty;
    return nameValid && aboutValid;
  }

  void _onChanged(String value) {
    setState(() => _isValid = _computeValid());
  }

  void _applyPrompt(String text) {
    setState(() {
      _bioController.text = text;
      _bioLength = text.length;
      _isValid = _computeValid();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    if (_isLoading || !(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      ref
          .read(onboardingDataProvider.notifier)
          .updateBasicInfo(
            firstName: _nameController.text.trim(),
            about: _bioController.text.trim(),
          );
      context.push(AppRoutes.dob);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final subTextColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;
    final counterColor = _bioLength >= _bioMaxLength
        ? AppColors.error
        : (isDark ? AppColors.darkTextHint : AppColors.lightTextHint);

    return OnboardingScaffold(
      step: 1,
      totalSteps: 9,
      title: "What's your\nfirst name?",
      subtitle: "This is how you'll appear to others on Milanzo.",
      onBack: () => context.pop(),
      bottomButton: AppButton(
        label: 'Continue',
        isLoading: _isLoading,
        onPressed: _isValid ? _onContinue : null,
      ),
      child: Form(
        key: _formKey,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: AppDurations.slow,
          curve: Curves.easeOut,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, (1 - value) * 16),
                child: child,
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                label: 'First Name',
                hintText: 'e.g. Ananya',
                controller: _nameController,
                autofocus: false,
                textInputAction: TextInputAction.next,
                validator: Validators.name,
                onChanged: _onChanged,
                prefixIcon: Icons.badge_outlined,
              ),
              AppSpacing.h24,
              Row(
                children: [
                  AppText(
                    title: 'About You',
                    fontFamily: AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.sm,
                    color: textColor,
                  ),
                  AppSpacing.w4,
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: (isDark
                          ? AppColors.darkSurface
                          : AppColors.lightSurface),
                      borderRadius: AppRadius.xs,
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: AppText(
                      title: '*',
                      fontFamily: AppFonts.urbanistMed,
                      fontSize: AppFontSize.xs,
                      color: subTextColor,
                    ),
                  ),
                ],
              ),
              AppSpacing.h8,
              Stack(
                children: [
                  AppTextField(
                    hintText:
                        'Coffee enthusiast, weekend hiker, always up for a spontaneous road trip...',
                    controller: _bioController,
                    maxLines: 4,
                    maxLength: _bioMaxLength,
                    textInputAction: TextInputAction.done,
                    keyboardType: TextInputType.multiline,
                  ),
                  Positioned(
                    right: 14,
                    bottom: 10,
                    child: AnimatedDefaultTextStyle(
                      duration: AppDurations.fast,
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistMed,
                        fontSize: AppFontSize.xs,
                        color: counterColor,
                      ),
                      child: AppText(title: '$_bioLength/$_bioMaxLength'),
                    ),
                  ),
                ],
              ),
              AppSpacing.h12,
              AppText(
                title: 'Need a spark?',
                fontFamily: AppFonts.urbanistMed,
                fontSize: AppFontSize.xs,
                color: subTextColor,
              ),
              AppSpacing.h8,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _sparkPrompts.map((prompt) {
                  final (emoji, text) = prompt;
                  return GestureDetector(
                    onTap: () => _applyPrompt(text),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.lightSurface,
                        borderRadius: AppRadius.circular,
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(emoji, style: const TextStyle(fontSize: 13)),
                          AppSpacing.w4,
                          AppText(
                            title: text.split(',').first,
                            fontFamily: AppFonts.urbanistSemiBold,
                            fontSize: AppFontSize.xs,
                            color: textColor,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              AppSpacing.h8,
            ],
          ),
        ),
      ),
    );
  }
}
