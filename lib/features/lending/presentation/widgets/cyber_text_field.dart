/// F25 Lending UI — CyberTextField.
///
/// Neon-styled text field with real-time validation.
/// Red neon border on error, accent border on focus.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

class CyberTextField extends StatelessWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String label;
  final String? hint;
  final String? errorText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? prefixText;
  final String? suffixText;
  final VoidCallback? onTap;
  final bool readOnly;
  final bool obscureText;
  final int maxLines;

  const CyberTextField({
    super.key,
    this.controller,
    this.focusNode,
    required this.label,
    this.hint,
    this.errorText,
    this.keyboardType,
    this.inputFormatters,
    this.prefixText,
    this.suffixText,
    this.onTap,
    this.readOnly = false,
    this.obscureText = false,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final hasError = errorText != null && errorText!.isNotEmpty;
    final borderColor = hasError
        ? AppColors.error
        : AppColors.border(brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label
        Text(
          label,
          style: AppTypography.caption(
            context,
            color: hasError
                ? AppColors.error
                : AppColors.textSecondary(brightness),
          ),
        ),
        const SizedBox(height: 6),
        // Field
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: hasError
                ? [
                    BoxShadow(
                      color: AppColors.error.withValues(alpha: 0.1),
                      blurRadius: 8,
                      spreadRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            onTap: onTap,
            readOnly: readOnly,
            obscureText: obscureText,
            maxLines: maxLines,
            style: AppTypography.body(
              context,
              color: AppColors.textPrimary(brightness),
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTypography.body(
                context,
                color: AppColors.textTertiary(brightness),
              ),
              prefixText: prefixText,
              suffixText: suffixText,
              prefixStyle: AppTypography.body(
                context,
                color: AppColors.textSecondary(brightness),
              ),
              suffixStyle: AppTypography.body(
                context,
                color: AppColors.textSecondary(brightness),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: borderColor,
                  width: hasError ? 1.5 : 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: hasError ? AppColors.error : AppColors.accent,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: AppColors.error,
                  width: 1.5,
                ),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: AppColors.error,
                  width: 2,
                ),
              ),
              filled: true,
              fillColor: brightness == Brightness.dark
                  ? AppColors.darkSurfaceMuted
                  : AppColors.lightSurfaceMuted,
            ),
          ),
        ),
        // Error text
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: AppTypography.caption(
              context,
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }
}
