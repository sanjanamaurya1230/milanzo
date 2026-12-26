import 'dart:async';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/errors/app_exception.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/network/account_block_service.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/featured/auth/model/verify_otp_result.dart';
import 'package:date_your_love/featured/auth/provider/auth_provider.dart';
import 'package:date_your_love/featured/auth/services/otp_autofill_service.dart';
import 'package:date_your_love/featured/auth/widgets/otp_input_field.dart';
import 'package:date_your_love/shared/buttons/app_back_button.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/milanzo_brand_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OtpScreen extends ConsumerStatefulWidget {
  final String phoneNumber;

  const OtpScreen({super.key, required this.phoneNumber});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const int _resendSeconds = 30;
  static const int _otpLength = 4;

  final ValueNotifier<int> _secondsLeft = ValueNotifier(_resendSeconds);
  final ValueNotifier<String> _code = ValueNotifier('');
  final OtpAutofillService _autofillService = OtpAutofillService();

  Timer? _timer;
  String? _autofillCode;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _startAutofillListener();
  }

  void _startTimer() {
    _secondsLeft.value = _resendSeconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft.value == 0) {
        timer.cancel();
      } else {
        _secondsLeft.value -= 1;
      }
    });
  }

  void _startAutofillListener() {
    unawaited(
      _autofillService.startListening(
        codeLength: _otpLength,
        onCodeDetected: (detected) {
          if (!mounted) return;
          setState(() {
            _autofillCode = detected;
            _errorText = null;
          });
        },
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _secondsLeft.dispose();
    _code.dispose();
    unawaited(_autofillService.dispose());
    super.dispose();
  }

  void _onVerify() {
    if (_code.value.length != _otpLength) return;
    if (ref.read(verifyOtpProvider).isLoading) return;
    setState(() => _errorText = null);
    ref
        .read(verifyOtpProvider.notifier)
        .verifyOtp(mobile: widget.phoneNumber, otp: _code.value);
  }

  void _onResend() {
    if (_secondsLeft.value > 0 || ref.read(sendOtpProvider).isLoading) return;
    setState(() => _errorText = null);
    ref.read(sendOtpProvider.notifier).sendOtp(widget.phoneNumber);
    _startTimer();
    _startAutofillListener();
  }

  String get _maskedPhone {
    final n = widget.phoneNumber;
    if (n.length < _otpLength) return n;
    final masked = n
        .substring(0, n.length - _otpLength)
        .replaceAll(RegExp(r'.'), '•');
    return '${AppStrings.defaultCountryCode} $masked${n.substring(n.length - _otpLength)}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = AppColors.textPrimary(isDark);
    final subTextColor = AppColors.textSecondary(isDark);
    final w = context.screenWidth;
    final h = context.screenHeight;

    final emblemSize = (w * 0.18).clamp(48.0, 64.0);
    final glowSize = w * 0.65;

    ref.listen<AsyncValue<VerifyOtpResult?>>(verifyOtpProvider, (
      previous,
      next,
    ) {
      next.when(
        data: (result) {
          if (result == null) return;
          AppToast.success(context, result.message);
          if (result.isRegistered) {
            context.go(AppRoutes.bottomNav);
          } else {
            context.push(AppRoutes.addEmail);
          }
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
              onDismiss: () {
                if (mounted) context.go(AppRoutes.login);
              },
            );
            return;
          }
          final msg = error.toString();
          setState(() => _errorText = msg);
          AppToast.error(context, msg);
        },
      );
    });

    ref.listen<AsyncValue<String?>>(sendOtpProvider, (previous, next) {
      next.whenOrNull(
        data: (message) {
          if (message == null) return;
          AppToast.success(context, message);
        },
        error: (error, _) {
          if (AccountBlockService.isBlockedAppException(error)) {
            final details = AccountBlockService.extractDetails(
              (error as AppException).data,
            );
            AccountBlockService.showBlockedDialog(
              context,
              message: details.message,
              reason: details.reason,
              onDismiss: () {
                if (mounted) context.go(AppRoutes.login);
              },
            );
            return;
          }
          AppToast.error(context, error.toString());
        },
      );
    });

    final verifyState = ref.watch(verifyOtpProvider);
    final sendOtpState = ref.watch(sendOtpProvider);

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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppBackButton(),
                      MilanzoEmblemBadge(size: emblemSize),
                    ],
                  ),
                  SizedBox(height: h * 0.035),
                  AppText(
                    title: AppStrings.otpTitle,
                    fontFamily: AppFonts.frauncesSemiBold,
                    fontSize: AppFontSize.title,
                    color: textColor,
                  ),
                  AppSpacing.h8,
                  Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistReg,
                        fontSize: AppFontSize.md,
                        color: subTextColor,
                        height: 1.4,
                      ),
                      children: [
                        const TextSpan(text: AppStrings.otpSubtitlePrefix),
                        TextSpan(
                          text: _maskedPhone,
                          style: const TextStyle(
                            fontFamily: AppFonts.urbanistBold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: h * 0.045),
                  Padding(
                    padding: AppPadding.horizontal,
                    child: OtpInputField(
                      length: _otpLength,
                      autofillCode: _autofillCode,
                      hasError: _errorText != null,
                      onChanged: (code) {
                        _code.value = code;
                        if (_errorText != null) {
                          setState(() => _errorText = null);
                        }
                      },
                      onCompleted: (code) {
                        _code.value = code;
                        _onVerify();
                      },
                    ),
                  ),
                  if (_errorText != null) ...[
                    AppSpacing.h14,
                    Center(
                      child: AppText(
                        title: _errorText!,
                        textAlign: TextAlign.center,
                        fontFamily: AppFonts.urbanistMed,
                        fontSize: AppFontSize.xs,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                  AppSpacing.h24,
                  Center(
                    child: sendOtpState.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        : ValueListenableBuilder<int>(
                            valueListenable: _secondsLeft,
                            builder: (context, seconds, _) {
                              return seconds > 0
                                  ? AppText(
                                      title: AppStrings.resendCodeIn(seconds),
                                      fontFamily: AppFonts.urbanistMed,
                                      fontSize: AppFontSize.md,
                                      color: subTextColor,
                                    )
                                  : GestureDetector(
                                      onTap: _onResend,
                                      child: const AppText(
                                        title: AppStrings.resendCode,
                                        fontFamily: AppFonts.urbanistBold,
                                        fontSize: AppFontSize.md,
                                        color: AppColors.primary,
                                      ),
                                    );
                            },
                          ),
                  ),
                  const Spacer(),
                  ValueListenableBuilder<String>(
                    valueListenable: _code,
                    builder: (context, code, _) {
                      final isLoading = verifyState.isLoading;
                      return AppButton(
                        label: AppStrings.verifyAndContinue,
                        isLoading: isLoading,
                        onPressed: code.length == _otpLength && !isLoading
                            ? _onVerify
                            : null,
                      );
                    },
                  ),
                  AppSpacing.h16,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
