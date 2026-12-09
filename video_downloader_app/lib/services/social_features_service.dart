import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

enum ShareActionStatus { success, missing, failure }

class ShareActionResult {
  const ShareActionResult.success()
    : status = ShareActionStatus.success,
      error = null;
  const ShareActionResult.missing([this.error])
    : status = ShareActionStatus.missing;
  const ShareActionResult.failure(this.error)
    : status = ShareActionStatus.failure;

  final ShareActionStatus status;
  final Object? error;

  bool get succeeded => status == ShareActionStatus.success;
}

typedef ShareFilesWriter =
    Future<ShareResultStatus> Function(List<XFile> files, {String? text});
typedef ClipboardWriter = Future<void> Function(String value);
typedef TargetShareWriter =
    Future<bool> Function(String filePath, String packageName);

class SocialFeaturesService {
  SocialFeaturesService._()
    : _shareWriter = null,
      _clipboardWriter = null,
      _targetShareWriter = null;

  @visibleForTesting
  SocialFeaturesService.forTesting({
    ShareFilesWriter? shareWriter,
    ClipboardWriter? clipboardWriter,
    TargetShareWriter? targetShareWriter,
  }) :
       // ignore: prefer_initializing_formals
       _shareWriter = shareWriter,
       // ignore: prefer_initializing_formals
       _clipboardWriter = clipboardWriter,
       // ignore: prefer_initializing_formals
       _targetShareWriter = targetShareWriter;

  static SocialFeaturesService? _instance;
  static SocialFeaturesService get instance {
    _instance ??= SocialFeaturesService._();
    return _instance!;
  }

  final ShareFilesWriter? _shareWriter;
  final ClipboardWriter? _clipboardWriter;
  final TargetShareWriter? _targetShareWriter;

  Future<ShareActionResult> shareVideo(String filePath, {String? text}) async {
    if (!await File(filePath).exists()) return const ShareActionResult.missing();
    try {
      final status = await (_shareWriter ?? _defaultShareWriter)(
        [XFile(filePath)],
        text: text ?? 'Shared via VidKit',
      );
      return status == ShareResultStatus.success
          ? const ShareActionResult.success()
          : ShareActionResult.failure(StateError('Share was dismissed'));
    } catch (e) {
      debugPrint('Failed to share video: $e');
      return ShareActionResult.failure(e);
    }
  }

  Future<void> showShareSheet(
    BuildContext context, {
    required String filePath,
    required String title,
    String? thumbnail,
  }) async {
    final colors = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiRadius.overlay),
        ),
      ),
      builder: (ctx) => ShareBottomSheet(
        filePath: filePath,
        title: title,
        thumbnail: thumbnail,
        onShare: () => shareVideo(filePath),
        onWhatsApp: () => shareToWhatsApp(filePath),
        onTelegram: () => shareToTelegram(filePath),
        onCopyLink: () => copyLink(filePath),
      ),
    );
  }

  Future<ShareActionResult> shareToWhatsApp(String filePath) {
    return _shareToNamedApp(
      filePath,
      packageName: 'com.whatsapp',
      text: 'Shared via VidKit',
    );
  }

  Future<ShareActionResult> shareToTelegram(String filePath) {
    return _shareToNamedApp(
      filePath,
      packageName: 'org.telegram.messenger',
      text: 'Shared via VidKit',
    );
  }

  Future<ShareActionResult> copyLink(String filePath) async {
    if (!await File(filePath).exists()) return const ShareActionResult.missing();
    try {
      await (_clipboardWriter ?? _defaultClipboardWriter)(filePath);
      return const ShareActionResult.success();
    } catch (e) {
      return ShareActionResult.failure(e);
    }
  }

  Future<ShareActionResult> _shareToNamedApp(
    String filePath, {
    required String packageName,
    String? text,
  }) async {
    if (!await File(filePath).exists()) return const ShareActionResult.missing();
    try {
      final targetWriter = _targetShareWriter;
      final targeted = targetWriter == null
          ? await _targetShareChannel.invokeMethod<bool>('shareToApp', {
              'filePath': filePath,
              'packageName': packageName,
              'text': text,
            })
          : await targetWriter(filePath, packageName);
      if (targeted == true) return const ShareActionResult.success();
    } catch (error) {
      debugPrint('Named share unavailable for $packageName: $error');
    }
    return shareVideo(filePath, text: text);
  }

  static const _targetShareChannel = MethodChannel(
    'com.nltdstudio.vidkit/target_share',
  );

  Future<ShareResultStatus> _defaultShareWriter(
    List<XFile> files, {
    String? text,
  }) async {
    final result = await Share.shareXFiles(files, text: text);
    return result.status;
  }

  Future<void> _defaultClipboardWriter(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
  }
}

class ShareBottomSheet extends StatefulWidget {
  const ShareBottomSheet({
    required this.filePath,
    required this.title,
    this.thumbnail,
    this.onShare,
    this.onWhatsApp,
    this.onTelegram,
    this.onCopyLink,
    super.key,
  });

  final String filePath;
  final String title;
  final String? thumbnail;
  final Future<ShareActionResult> Function()? onShare;
  final Future<ShareActionResult> Function()? onWhatsApp;
  final Future<ShareActionResult> Function()? onTelegram;
  final Future<ShareActionResult> Function()? onCopyLink;

  @override
  State<ShareBottomSheet> createState() => _ShareBottomSheetState();
}

class _ShareBottomSheetState extends State<ShareBottomSheet> {
  bool _busy = false;

  Future<void> _run(
    Future<ShareActionResult> Function()? action, {
    String? successMessage,
  }) async {
    if (_busy || action == null) return;
    setState(() => _busy = true);
    late final ShareActionResult result;
    try {
      result = await action();
    } catch (error) {
      result = ShareActionResult.failure(error);
    }
    if (!mounted) return;
    if (result.succeeded) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      if (successMessage != null) {
        messenger?.showSnackBar(SnackBar(content: Text(successMessage)));
      }
      return;
    }
    setState(() => _busy = false);
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.status == ShareActionStatus.missing
              ? l10n.downloadsShareFileMissing
              : l10n.shareFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(UiSpacing.section),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: UiSpacing.content),
            Text(
              l10n.shareSheetTitle,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: UiSpacing.content),
            if (widget.thumbnail != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(UiRadius.card),
                child: Image.file(
                  File(widget.thumbnail!),
                  height: 100,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: UiSpacing.related),
            Text(
              widget.title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: UiSpacing.section),
            Wrap(
              spacing: UiSpacing.standard,
              runSpacing: UiSpacing.standard,
              alignment: WrapAlignment.center,
              children: [
                _ShareOption(
                  icon: Icons.share,
                  label: l10n.shareGenericAction,
                  color: colors.primary,
                  enabled: !_busy,
                  onTap: () => _run(
                    widget.onShare ??
                        () => SocialFeaturesService.instance.shareVideo(
                          widget.filePath,
                        ),
                    successMessage: l10n.shareCompleted,
                  ),
                ),
                _ShareOption(
                  icon: Icons.chat,
                  label: l10n.shareWhatsAppAction,
                  color: VidKitColors.success,
                  enabled: !_busy,
                  onTap: () => _run(
                    widget.onWhatsApp ??
                        () => SocialFeaturesService.instance.shareToWhatsApp(
                          widget.filePath,
                        ),
                    successMessage: l10n.shareCompleted,
                  ),
                ),
                _ShareOption(
                  icon: Icons.telegram,
                  label: l10n.shareTelegramAction,
                  color: colors.primary,
                  enabled: !_busy,
                  onTap: () => _run(
                    widget.onTelegram ??
                        () => SocialFeaturesService.instance.shareToTelegram(
                          widget.filePath,
                        ),
                    successMessage: l10n.shareCompleted,
                  ),
                ),
                _ShareOption(
                  icon: Icons.link,
                  label: l10n.shareCopyLinkAction,
                  color: VidKitColors.pro,
                  enabled: !_busy,
                  onTap: () => _run(
                    widget.onCopyLink ??
                        () => SocialFeaturesService.instance.copyLink(
                          widget.filePath,
                        ),
                    successMessage: l10n.shareCopied,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UiSpacing.content),
          ],
        ),
      ),
    );
  }
}

class _ShareOption extends StatelessWidget {
  const _ShareOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(UiRadius.overlay),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(UiRadius.overlay),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: UiSpacing.compact),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
