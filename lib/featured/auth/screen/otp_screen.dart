import 'dart:async';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/featured/auth/model/verify_otp_result.dart';
import 'package:date_your_love/featured/auth/provider/auth_provider.dart';
import 'package:date_your_love/shared/buttons/app_back_button.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  final ValueNotifier<int> _secondsLeft = ValueNotifier(_resendSeconds);
  final ValueNotifier<String> _code = ValueNotifier('');
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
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

  @override
  void dispose() {
    _timer?.cancel();
    _secondsLeft.dispose();
    _code.dispose();
    super.dispose();
  }

  void _onVerify() {
    if (_code.value.length != 4) return;
    ref.read(verifyOtpProvider.notifier).verifyOtp(
      mobile: widget.phoneNumber,
      otp: _code.value,
    );
  }

  void _onResend() {
    if (_secondsLeft.value > 0) return;
    ref.read(sendOtpProvider.notifier).sendOtp(widget.phoneNumber);
    _startTimer();
  }

  String get _maskedPhone {
    final n = widget.phoneNumber;
    if (n.length < 4) return n;
    return '+91 ${n.substring(0, n.length - 4).replaceAll(RegExp(r'.'), '•')}${n.substring(n.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = AppColors.textPrimary(isDark);
    final subTextColor = AppColors.textSecondary(isDark);

    ref.listen<AsyncValue<VerifyOtpResult?>>(verifyOtpProvider, (previous, next) {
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
          AppToast.error(context, error.toString());
        },
      );
    });

    final verifyState = ref.watch(verifyOtpProvider);
    ref.listen<AsyncValue<String?>>(sendOtpProvider, (previous, next) {
      next.whenOrNull(
        data: (message) {
          if (message == null) return;
          AppToast.success(context, message);
        },
        error: (error, _) => AppToast.error(context, error.toString()),
      );
    });

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: Padding(
          padding: AppPadding.screen,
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
                  Icons.mark_email_read_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              AppSpacing.h24,
              AppText(
                title: 'Enter the code',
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
                    const TextSpan(text: 'We sent a 4-digit code to '),
                    TextSpan(
                      text: _maskedPhone,
                      style: const TextStyle(
                        fontFamily: AppFonts.urbanistBold,
                        color: AppColors.violet,
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.h40,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: _OtpInputField(
                  length: 4,
                  onChanged: (code) => _code.value = code,
                  onCompleted: (code) => _code.value = code,
                ),
              ),
              AppSpacing.h32,
              Center(
                child: ValueListenableBuilder<int>(
                  valueListenable: _secondsLeft,
                  builder: (context, seconds, _) {
                    return seconds > 0
                        ? AppText(
                      title:
                      'Resend code in 00:${seconds.toString().padLeft(2, '0')}',
                      fontFamily: AppFonts.urbanistMed,
                      fontSize: AppFontSize.md,
                      color: subTextColor,
                    )
                        : GestureDetector(
                      onTap: _onResend,
                      child: const AppText(
                        title: 'Resend Code',
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: AppFontSize.md,
                        color: AppColors.violet,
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
                    label: 'Verify & Continue',
                    isLoading: isLoading,
                    onPressed: code.length == 4 && !isLoading ? _onVerify : null,
                  );
                },
              ),
              AppSpacing.h16,
            ],
          ),
        ),
      ),
    );
  }
}


class _OtpInputField extends StatefulWidget {
  final int length;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onCompleted;

  const _OtpInputField({
    required this.length,
    required this.onChanged,
    required this.onCompleted,
  });

  @override
  State<_OtpInputField> createState() => _OtpInputFieldState();
}

class _OtpInputFieldState extends State<_OtpInputField> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    _focusNodes = List.generate(widget.length, (_) => FocusNode());
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _currentCode => _controllers.map((c) => c.text).join();

  void _handleChanged(int index, String value) {
    if (value.length > 1) {
      // Handles pasted multi-digit input landing in one field.
      _distributePasted(index, value);
      return;
    }

    if (value.isNotEmpty && index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
    }

    final code = _currentCode;
    widget.onChanged(code);
    if (code.length == widget.length) {
      widget.onCompleted(code);
      FocusScope.of(context).unfocus();
    }
  }

  void _distributePasted(int startIndex, String pasted) {
    final digits = pasted.replaceAll(RegExp(r'\D'), '');
    var cursor = startIndex;
    for (final ch in digits.split('')) {
      if (cursor >= widget.length) break;
      _controllers[cursor].text = ch;
      cursor++;
    }
    final nextEmpty = cursor.clamp(0, widget.length - 1);
    _focusNodes[nextEmpty].requestFocus();

    final code = _currentCode;
    widget.onChanged(code);
    if (code.length == widget.length) {
      widget.onCompleted(code);
      FocusScope.of(context).unfocus();
    }
  }

  void _handleBackspace(int index) {
    if (_controllers[index].text.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
      _controllers[index - 1].clear();
      widget.onChanged(_currentCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(widget.length, (index) {
        return SizedBox(
          width: 50,
          height: 50,
          child: KeyboardListener(
            focusNode: FocusNode(skipTraversal: true),
            onKeyEvent: (event) {
              if (event is KeyDownEvent &&
                  event.logicalKey == LogicalKeyboardKey.backspace) {
                _handleBackspace(index);
              }
            },
            child: TextField(
              controller: _controllers[index],
              focusNode: _focusNodes[index],
              autofocus: index == 0,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              maxLength: 1,
              style: const TextStyle(
                fontSize: AppFontSize.xl,
                fontWeight: FontWeight.w900,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: InputDecoration(
                counterText: '',
                contentPadding: EdgeInsets.zero,
                fillColor: Colors.transparent,
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey.shade400, width: 2),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
              onChanged: (value) => _handleChanged(index, value),
            ),
          ),
        );
      }),
    );
  }
}
