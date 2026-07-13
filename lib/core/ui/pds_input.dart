import 'package:flutter/material.dart';

import '../theme/pds_tokens.dart';

/// shadcn-style form field: optional label above, themed TextFormField below.
/// All visual styling comes from InputDecorationTheme in PdsTheme — this
/// wrapper only adds the label/help layout so forms look identical.
class PdsInput extends StatelessWidget {
  const PdsInput({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.validator,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onFieldSubmitted,
    this.prefixIcon,
    this.suffixIcon,
    this.enabled = true,
    this.maxLines = 1,
    this.readOnly = false,
    this.onTap,
  });

  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final void Function(String)? onFieldSubmitted;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool enabled;
  final int maxLines;

  /// For picker-backed fields (dates, dropdown sheets): field is not
  /// typeable, tapping anywhere fires [onTap].
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: PdsType.label),
          const SizedBox(height: PdsSpacing.sm),
        ],
        TextFormField(
          controller: controller,
          validator: validator,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onFieldSubmitted: onFieldSubmitted,
          enabled: enabled,
          maxLines: maxLines,
          readOnly: readOnly,
          onTap: onTap,
          style: PdsType.body,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: prefixIcon == null
                ? null
                : Icon(prefixIcon, size: 20, color: PdsColors.mutedForeground),
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }
}
