import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:flutter/material.dart';

class AppText extends StatelessWidget {
  final String title;
  final double? fontSize;
  final FontWeight? fontWeight;
  final FontStyle? fontStyle;
  final String? fontFamily;
  final Color? color;
  final int? maxLines;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final double? letterSpacing;
  final double? height;
  final TextDecoration? decoration;
  final Color? decorationColor;

  const AppText({
    super.key,
    required this.title,
    this.fontSize,
    this.fontWeight,
    this.fontStyle,
    this.fontFamily,
    this.color,
    this.maxLines,
    this.textAlign,
    this.overflow,
    this.letterSpacing,
    this.height,
    this.decoration,
    this.decorationColor,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
      style: TextStyle(
        fontFamily: fontFamily ?? AppFonts.urbanistReg,
        fontSize: fontSize ?? AppFontSize.md,
        fontWeight: fontWeight ?? AppFontWeights.regular,
        color: color ?? Theme.of(context).colorScheme.onSurface,
        fontStyle: fontStyle ?? FontStyle.normal,
        letterSpacing: letterSpacing,
        height: height,
        decoration: decoration,
        decorationColor: decorationColor,
      ),
    );
  }
}