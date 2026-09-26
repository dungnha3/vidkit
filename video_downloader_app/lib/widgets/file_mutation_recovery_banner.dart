import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/file_mutation_coordinator.dart';

class FileMutationRecoveryBanner extends ConsumerStatefulWidget {
  const FileMutationRecoveryBanner({super.key});
  @override
  ConsumerState<FileMutationRecoveryBanner> createState() =>
      _RecoveryBannerState();
}

class _RecoveryBannerState extends ConsumerState<FileMutationRecoveryBanner> {
  bool _retrying = false;
  Future<void> _retry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      final remaining = await ref
          .read(fileMutationCoordinatorProvider)
          .recoverPending();
      if (mounted && remaining == 0) {
        ref.read(downloadLibraryRevisionProvider.notifier).markChanged();
      }
    } catch (_) {
      // Busy/storage failure retains the existing recovery message and Retry.
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final coordinator = ref.watch(fileMutationCoordinatorProvider);
    final l10n = AppLocalizations.of(context)!;
    return ValueListenableBuilder<int>(
      valueListenable: coordinator.pendingRecovery,
      builder: (_, pending, __) => pending == 0
          ? const SizedBox.shrink()
          : SafeArea(
              bottom: false,
              child: MaterialBanner(
                content: Text(l10n.fileMutationRecoveryPending),
                actions: [
                  TextButton(
                    onPressed: _retrying ? null : _retry,
                    child: Text(l10n.actionRetry),
                  ),
                ],
              ),
            ),
    );
  }
}
