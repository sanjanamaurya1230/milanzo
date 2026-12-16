import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/utils/validators.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/shared/buttons/app_back_button.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/textfield/app_textfield.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AddEmailScreen extends ConsumerStatefulWidget {
  const AddEmailScreen({super.key});

  @override
  ConsumerState<AddEmailScreen> createState() => _AddEmailScreenState();
}

class _AddEmailScreenState extends ConsumerState<AddEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(
    text: ref.read(onboardingDataProvider).email,
  );
  bool _isValid = false;

  @override
  void initState() {
    super.initState();
    _isValid = Validators.email(_emailController.text) == null;
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() => _isValid = Validators.email(value) == null);
  }

  void _onContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    ref.read(onboardingDataProvider.notifier).updateEmail(_emailController.text.trim());
    context.push(AppRoutes.firstName);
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

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Padding(
          padding: AppPadding.screen,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppBackButton(),
                AppSpacing.h24,
                Container(
                  height: context.screenHeight * 0.09,
                  width: context.screenWidth * 0.2,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                    boxShadow: [AppColors.primaryGlow()],
                  ),
                  child: const Icon(
                    Icons.alternate_email_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                AppSpacing.h24,
                AppText(
                  title: 'What\'s your\nemail?',
                  fontFamily: AppFonts.frauncesSemiBold,
                  fontSize: AppFontSize.display,
                  height: 1.1,
                  color: textColor,
                ),
                AppSpacing.h12,
                AppText(
                  title:
                  'We\'ll send you match updates and use it to help recover your account.',
                  fontFamily: AppFonts.urbanistReg,
                  fontSize: AppFontSize.md,
                  color: subTextColor,
                  height: 1.4,
                ),
                AppSpacing.h32,
                AppTextField(
                  label: 'Email Address',
                  hintText: 'you@example.com',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  prefixIcon: Icons.mail_outline_rounded,
                  onChanged: _onChanged,
                  validator: Validators.email,
                ),
                AppSpacing.h12,
                Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: AppSizes.iconSm,
                      color: AppColors.violetLight,
                    ),
                    AppSpacing.w8,
                    Expanded(
                      child: AppText(
                        title:
                        'Your email stays private and is never shown on your profile.',
                        fontFamily: AppFonts.urbanistReg,
                        fontSize: AppFontSize.xs,
                        color: subTextColor,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                AppButton(
                  label: 'Continue',
                  onPressed: _isValid ? _onContinue : null,
                ),
                AppSpacing.h16,
              ],
            ),
          ),
        ),
      ),
    );
  }
}