import 'package:flutter/material.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class FlatLabel extends StatelessWidget {
  const FlatLabel({required this.text, super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: UiSpacing.section,
        right: UiSpacing.section,
        top: UiSpacing.section,
        bottom: UiSpacing.compact,
      ),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class FlatSetting extends StatelessWidget {
  const FlatSetting({
    required this.icon,
    required this.label,
    super.key,
    this.subtitle,
    this.iconColor,
    this.right,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color? iconColor;
  final Widget? right;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = this.subtitle?.trim();

    return Semantics(
      button: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: UiSpacing.section,
                vertical: UiSpacing.compact,
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    color: iconColor ?? theme.colorScheme.onSurfaceVariant,
                    size: 20,
                  ),
                  const SizedBox(width: UiSpacing.related),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        if (subtitle != null && subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (right != null) ...[
                    const SizedBox(width: UiSpacing.related),
                    right!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FlatToggle extends StatelessWidget {
  const FlatToggle({required this.value, required this.onChanged, super.key});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Switch(
      value: value,
      onChanged: onChanged,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
