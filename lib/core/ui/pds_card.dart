import 'package:flutter/material.dart';

import '../theme/pds_tokens.dart';

/// shadcn card: white surface, 1px border, lg radius, no shadow.
/// Use for every boxed surface — dashboards, forms, list containers.
class PdsCard extends StatelessWidget {
  const PdsCard({
    super.key,
    required this.child,
    this.padding = PdsSpacing.card,
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? PdsColors.card,
        borderRadius: PdsRadius.lgBr,
        border: Border.all(color: PdsColors.border),
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, borderRadius: PdsRadius.lgBr, child: card),
    );
  }
}

/// Card header block: title + optional description, per shadcn CardHeader.
class PdsCardHeader extends StatelessWidget {
  const PdsCardHeader({super.key, required this.title, this.description, this.trailing});

  final String title;
  final String? description;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: PdsType.h4),
              if (description != null) ...[
                const SizedBox(height: PdsSpacing.xs),
                Text(description!, style: PdsType.muted),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
