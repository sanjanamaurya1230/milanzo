import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/errors/app_exception.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/network/account_block_service.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/core/utils/validators.dart';
import 'package:date_your_love/featured/auth/provider/auth_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/textfield/app_textfield.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/milanzo_brand_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _onContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    ref.read(sendOtpProvider.notifier).sendOtp(_phoneController.text);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = AppColors.textPrimary(isDark);
    final subTextColor = AppColors.textSecondary(isDark);
    final w = context.screenWidth;
    final h = context.screenHeight;

    final emblemSize = (w * 0.18).clamp(58.0, 74.0);
    final glowSize = w * 0.65;

    ref.listen<AsyncValue<String?>>(sendOtpProvider, (previous, next) {
      next.when(
        data: (message) {
          if (message == null) return;
          AppToast.success(context, message);
          context.push(AppRoutes.otp, extra: _phoneController.text);
        },
        loading: () {},
        error: (error, _) {
          if (AccountBlockService.isBlockedAppException(error)) {
            final details = AccountBlockService.extractDetails(
              (error as AppException).data,
            );
            AccountBlockService.showBlockedDialog(
              context,
              message: details.message,
              reason: details.reason,
            );
            return;
          }
          AppToast.error(context, error.toString());
        },
      );
    });

    final sendState = ref.watch(sendOtpProvider);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: isDark
                  ? AppColors.duskGradient
                  : AppColors.splashGradient,
            ),
          ),
          Positioned(
            top: -glowSize * 0.35,
            right: -glowSize * 0.28,
            child: AmbientGlow(
              size: glowSize,
              color: AppColors.goldLight.withValues(
                alpha: isDark ? 0.10 : 0.28,
              ),
            ),
          ),
          Positioned(
            bottom: -glowSize * 0.3,
            left: -glowSize * 0.3,
            child: AmbientGlow(
              size: glowSize,
              color: AppColors.primaryLight.withValues(
                alpha: isDark ? 0.14 : 0.20,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: AppPadding.screen,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: h * 0.025),
                    Row(
                      children: [
                        MilanzoEmblemBadge(size: emblemSize),
                        AppSpacing.w12,
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              title: AppStrings.appName,
                              fontFamily: AppFonts.frauncesSemiBold,
                              fontSize: AppFontSize.xl,
                              color: textColor,
                              letterSpacing: 0.3,
                            ),
                            AppSpacing.h4,
                            IntertwinedHeartsDivider(lineWidth: w * 0.06),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: h * 0.04),
                    AppText(
                      title: AppStrings.loginTitle,
                      fontFamily: AppFonts.frauncesSemiBold,
                      fontSize: AppFontSize.title,
                      height: 1.12,
                      color: textColor,
                    ),
                    AppSpacing.h10,
                    AppText(
                      title: AppStrings.loginSubtitle,
                      fontFamily: AppFonts.urbanistReg,
                      fontSize: AppFontSize.md,
                      color: subTextColor,
                      height: 1.4,
                    ),
                    SizedBox(height: h * 0.035),
                    AppTextField(
                      label: AppStrings.mobileNumberLabel,
                      hintText: AppStrings.mobileNumberHint,
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      maxLength: 10,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: Validators.phone,
                      prefix: Padding(
                        padding: EdgeInsets.only(
                          left: w * 0.03,
                          right: w * 0.025,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              AppStrings.countryFlag,
                              style: TextStyle(fontSize: AppFontSize.xl),
                            ),
                            AppSpacing.w4,
                            const AppText(
                              title: AppStrings.defaultCountryCode,
                              fontFamily: AppFonts.urbanistBold,
                              fontSize: AppFontSize.lg,
                              color: AppColors.primary,
                            ),
                            AppSpacing.w8,
                            Container(
                              height: h * 0.028,
                              width: 1,
                              color: AppColors.border(isDark),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistReg,
                          fontSize: AppFontSize.xs,
                          color: subTextColor,
                          height: 1.5,
                        ),
                        children: const [
                          TextSpan(text: AppStrings.termsPrefix),
                          TextSpan(
                            text: AppStrings.termsOfService,
                            style: TextStyle(
                              color: AppColors.primary,
                              fontFamily: AppFonts.urbanistSemiBold,
                            ),
                          ),
                          TextSpan(text: AppStrings.termsAnd),
                          TextSpan(
                            text: AppStrings.privacyPolicy,
                            style: TextStyle(
                              color: AppColors.primary,
                              fontFamily: AppFonts.urbanistSemiBold,
                            ),
                          ),
                          TextSpan(text: AppStrings.termsSuffix),
                        ],
                      ),
                    ),
                    AppSpacing.h16,
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _phoneController,
                      builder: (context, value, _) {
                        final isValidPhone = Validators.isValidPhone(
                          value.text,
                        );
                        final isLoading = sendState.isLoading;
                        return AppButton(
                          label: AppStrings.continueLabel,
                          isLoading: isLoading,
                          onPressed: isValidPhone && !isLoading
                              ? _onContinue
                              : null,
                        );
                      },
                    ),
                    AppSpacing.h16,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
