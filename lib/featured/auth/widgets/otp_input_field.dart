import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class OtpInputField extends StatefulWidget {
  final int length;
  final String? autofillCode;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onCompleted;

  const OtpInputField({
    super.key,
    required this.length,
    this.autofillCode,
    this.hasError = false,
    required this.onChanged,
    required this.onCompleted,
  });

  @override
  State<OtpInputField> createState() => _OtpInputFieldState();
}

class _OtpInputFieldState extends State<OtpInputField> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    _focusNodes = List.generate(widget.length, (_) => FocusNode());
  }

  @override
  void didUpdateWidget(covariant OtpInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.autofillCode;
    if (incoming != null &&
        incoming != oldWidget.autofillCode &&
        incoming.length == widget.length &&
        incoming != _currentCode) {
      _applyFullCode(incoming);
    }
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

  void _applyFullCode(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    for (var i = 0; i < widget.length; i++) {
      _controllers[i].text = i < digits.length ? digits[i] : '';
    }
    final code = _currentCode;
    widget.onChanged(code);
    if (code.length == widget.length) {
      FocusScope.of(context).unfocus();
      widget.onCompleted(code);
    }
  }

  void _handleChanged(int index, String value) {
    if (value.length > 1) {
      _distributePasted(index, value);
      return;
    }

    if (value.isNotEmpty && index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
    }

    final code = _currentCode;
    widget.onChanged(code);
    if (code.length == widget.length) {
      FocusScope.of(context).unfocus();
      widget.onCompleted(code);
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
      FocusScope.of(context).unfocus();
      widget.onCompleted(code);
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
    final boxSize = (context.screenWidth * 0.13).clamp(48.0, 56.0);
    final idleBorderColor =
        widget.hasError ? AppColors.error : AppColors.border(isDark);
    final activeBorderColor =
        widget.hasError ? AppColors.error : AppColors.primary;

    return AutofillGroup(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(widget.length, (index) {
          return SizedBox(
            width: boxSize,
            height: boxSize,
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
                autofillHints:
                    index == 0 ? const [AutofillHints.oneTimeCode] : null,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                maxLength: 1,
                style: const TextStyle(
                  fontSize: AppFontSize.xl,
                  fontWeight: AppFontWeights.black,
                ),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                  fillColor: AppColors.transparent,
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: idleBorderColor, width: 2),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: activeBorderColor, width: 2),
                  ),
                ),
                onChanged: (value) => _handleChanged(index, value),
              ),
            ),
          );
        }),
      ),
    );
  }
}
