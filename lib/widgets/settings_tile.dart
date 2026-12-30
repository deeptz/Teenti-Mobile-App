import 'package:flutter/material.dart';

/// One row on the settings screen. Every row uses the same leading space, so
/// all the text on the screen starts on one line. Sizes step down from the
/// section title (17) to the row (14) to its details (12).
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.color,
    this.strong = false,
    this.onTap,
  });

  static const double leadingWidth = 36;

  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  /// For the icon and the title, e.g. red for signing out.
  final Color? color;

  /// Semi-bold, for names and for the main rows of a page.
  final bool strong;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final scheme = theme.colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minVerticalPadding: 12,
      horizontalTitleGap: 12,
      minLeadingWidth: leadingWidth,
      titleAlignment: ListTileTitleAlignment.center,
      iconColor: color ?? scheme.onSurfaceVariant,
      leading: SizedBox(width: leadingWidth, child: Center(child: leading)),
      title: Text(
        title,
        style: (strong ? text.titleSmall : text.bodyMedium)
            ?.copyWith(color: color ?? scheme.onSurface),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
