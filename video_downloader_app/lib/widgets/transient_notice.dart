import 'package:flutter/material.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

/// Shared visual treatment for short-lived feedback shown inside a SnackBar.
class VidKitTransientNotice extends StatelessWidget {
  const VidKitTransientNotice({
    required this.message,
    required this.icon,
    required this.iconColor,
    this.actions,
    super.key,
  });

  final String message;
  final IconData icon;
  final Color iconColor;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final snackBarTheme = Theme.of(context).snackBarTheme;
    final messageStyle = snackBarTheme.contentTextStyle?.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 1.35,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: ExcludeSemantics(
                child: Icon(icon, color: iconColor, size: 16),
              ),
            ),
            const SizedBox(width: UiSpacing.compact),
            Expanded(child: Text(message, style: messageStyle)),
          ],
        ),
        if (actions != null) ...[
          const SizedBox(height: UiSpacing.related),
          Align(alignment: AlignmentDirectional.centerEnd, child: actions!),
        ],
      ],
    );
  }
}
