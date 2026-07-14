import 'package:flutter/material.dart';

import '../theme/pds_tokens.dart';

/// Standard list row: icon chip + title/subtitle + trailing.
/// Drawer items, settings rows, directory entries all use this shape.
class PdsListTile extends StatelessWidget {
  const PdsListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.trailing,
    this.onTap,
    this.selected = false,
    this.destructive = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final fg = destructive ? PdsColors.destructive : PdsColors.foreground;
    final ic = destructive ? PdsColors.destructive : (iconColor ?? PdsColors.mutedForeground);

    return Material(
      color: selected ? PdsColors.accentSoft : Colors.transparent,
      borderRadius: PdsRadius.mdBr,
      child: InkWell(
        onTap: onTap,
        borderRadius: PdsRadius.mdBr,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PdsSpacing.md,
            vertical: PdsSpacing.md - 2,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 21, color: selected ? PdsColors.accent : ic),
                const SizedBox(width: PdsSpacing.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: selected ? PdsColors.accent : fg,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: PdsType.muted),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Uppercase group label above a set of tiles (drawer sections, form groups).
class PdsSectionLabel extends StatelessWidget {
  const PdsSectionLabel(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        PdsSpacing.lg,
        PdsSpacing.lg,
        PdsSpacing.lg,
        PdsSpacing.xs,
      ),
      child: Text(title.toUpperCase(), style: PdsType.overline),
    );
  }
}
