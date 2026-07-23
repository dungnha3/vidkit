import 'package:flutter/material.dart';
import 'package:video_downloader_app/features/settings/subscription_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

class NoAdsButton extends ConsumerWidget {
  const NoAdsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscription = ref.watch(subscriptionProvider);
    if (subscription.isPro) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(MaterialPageRoute(
          builder: (context) => const SubscriptionScreen(),
        ));
      },
      child: Container(
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFFF3B30).withValues(alpha: 0.1),
          border: Border.all(color: const Color(0xFFFF3B30), width: 1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.not_interested, color: Color(0xFFFF3B30), size: 14),
            Text(
              'NO ADS',
              style: TextStyle(
                color: Color(0xFFFF3B30),
                fontSize: 8,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
