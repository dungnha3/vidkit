import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/features/settings/subscription_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

class NoAdsButton extends ConsumerWidget {
  const NoAdsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscription = ref.watch(subscriptionProvider);
    if (subscription.isPro) return const SizedBox.shrink();

    return IconButton(
      tooltip: AppLocalizations.of(context)!.settingsUpgradeProTitle,
      color: Theme.of(context).colorScheme.primary,
      onPressed: () {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(builder: (context) => const SubscriptionScreen()),
        );
      },
      icon: const Icon(Icons.workspace_premium_outlined),
    );
  }
}
