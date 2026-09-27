import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/services/purchase_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

enum _PackagePurchaseType { recurring, prepaid, lifetime, unknown }

class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({this.closeOnVideoPass = false, super.key});

  final bool closeOnVideoPass;

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  AsyncValue<List<Package>> _packages = const AsyncLoading();
  Package? _selectedPackage;
  bool _isPurchasing = false;
  bool _isRestoring = false;
  bool _isManagingSubscription = false;
  bool _isWatchingRewardedAd = false;
  String? _purchaseMessage;
  bool _purchaseMessageIsError = false;
  String? _restoreMessage;
  bool _restoreMessageIsError = false;

  @override
  void initState() {
    super.initState();
    _loadPackages();
  }

  Future<void> _loadPackages() async {
    setState(() => _packages = const AsyncLoading());
    try {
      final packages = await ref.read(purchaseServiceProvider).getOfferings();
      if (!mounted) return;
      setState(() {
        _packages = AsyncData(packages);
        _selectedPackage = null;
      });
    } catch (error, stackTrace) {
      if (!mounted) return;
      setState(() => _packages = AsyncError(error, stackTrace));
    }
  }

  Future<void> _purchase() async {
    final package = _selectedPackage;
    if (package == null || _isPurchasing) return;

    setState(() {
      _isPurchasing = true;
      _purchaseMessage = null;
      _purchaseMessageIsError = false;
    });
    PurchaseAttemptResult result;
    try {
      result = await ref.read(purchaseServiceProvider).purchasePackage(package);
    } catch (_) {
      result = const PurchaseAttemptResult(PurchaseAttemptStatus.failed);
    } finally {
      if (mounted) setState(() => _isPurchasing = false);
    }
    if (!mounted) return;

    if (result.status == PurchaseAttemptStatus.purchased) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.subscriptionPurchaseSuccess,
          ),
        ),
      );
      Navigator.of(context).pop<bool>(true);
    } else if (result.status == PurchaseAttemptStatus.cancelled) {
      setState(() {
        _purchaseMessage =
            AppLocalizations.of(context)!.subscriptionPurchaseCancelled;
        _purchaseMessageIsError = false;
      });
    } else {
      setState(() {
        _purchaseMessage =
            AppLocalizations.of(context)!.subscriptionPurchaseFailed;
        _purchaseMessageIsError = true;
      });
    }
  }

  Future<void> _restorePurchases() async {
    if (_isRestoring) return;
    setState(() => _isRestoring = true);
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _restoreMessage = null;
      _restoreMessageIsError = false;
    });
    RestoreAttemptResult result;
    try {
      result = await ref.read(purchaseServiceProvider).restorePurchases();
    } catch (_) {
      result = const RestoreAttemptResult(RestoreAttemptStatus.failed);
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
    if (!mounted) return;
    final message = switch (result.status) {
      RestoreAttemptStatus.restored => l10n.subscriptionRestoreSuccess,
      RestoreAttemptStatus.noPurchases => l10n.subscriptionRestoreNoPurchases,
      RestoreAttemptStatus.failed => l10n.subscriptionRestoreFailed,
    };
    setState(() {
      _restoreMessage = message;
      _restoreMessageIsError = result.status == RestoreAttemptStatus.failed;
    });
  }

  Future<void> _manageSubscription() async {
    if (_isManagingSubscription) return;

    setState(() => _isManagingSubscription = true);
    var opened = false;
    try {
      opened = await ref
          .read(purchaseServiceProvider)
          .openSubscriptionManagement();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _isManagingSubscription = false);

    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.subscriptionManageFailed),
        ),
      );
    }
  }

  Future<void> _watchRewardedAd() async {
    if (_isWatchingRewardedAd) return;

    setState(() => _isWatchingRewardedAd = true);
    final l10n = AppLocalizations.of(context)!;
    final subscriptionNotifier = ref.read(subscriptionProvider.notifier);
    RewardedAdResult result;
    try {
      result = await ref
          .read(adServiceProvider)
          .showRewardedAd(
            onRewarded: (_) => subscriptionNotifier.grantVideoProPass(),
          );
    } catch (_) {
      result = RewardedAdResult.failedToShow;
    }

    if (!mounted) return;
    setState(() => _isWatchingRewardedAd = false);

    final subscription = ref.read(subscriptionProvider);
    final message = switch (result) {
      RewardedAdResult.earned when subscription.hasVideoProPass =>
        l10n.subscriptionRewardedSuccess,
      RewardedAdResult.earned => l10n.subscriptionRewardedFailed,
      RewardedAdResult.unavailable => l10n.subscriptionRewardedUnavailable,
      RewardedAdResult.dismissed => l10n.subscriptionRewardedDismissed,
      RewardedAdResult.failedToShow => l10n.subscriptionRewardedFailed,
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    if (result == RewardedAdResult.earned &&
        subscription.hasVideoProPass &&
        widget.closeOnVideoPass) {
      Navigator.of(context).pop<bool>(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final subscription = ref.watch(subscriptionProvider);
    
    if (!subscription.isEntitlementLoaded) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.of(context).pop<bool>(false),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (subscription.entitlementLoadFailed) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.of(context).pop<bool>(false),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(UiSpacing.section),
            child: _StatusMessage(
              message: l10n.subscriptionPackagesError,
              onRetry: _loadPackages,
            ),
          ),
        ),
      );
    }

    final selectedPackage = _selectedPackage;
    final billingDisclosure = selectedPackage == null
        ? null
        : _billingDisclosure(l10n, selectedPackage);
    final activeStatus = switch (subscription.proAccessType) {
      ProAccessType.recurring => l10n.subscriptionActiveRecurring,
      ProAccessType.lifetime => l10n.subscriptionActiveLifetime,
      ProAccessType.other => l10n.subscriptionActivePro,
      ProAccessType.none => null,
    };

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.of(context).pop<bool>(false),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            UiSpacing.section,
            UiSpacing.compact,
            UiSpacing.section,
            UiSpacing.section,
          ),
          children: [
            Center(
              child: Container(
                key: const ValueKey('subscription-hero'),
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [VidKitColors.pro, VidKitColors.proDark],
                  ),
                  borderRadius: BorderRadius.circular(UiRadius.large),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: Colors.white,
                  size: 44,
                ),
              ),
            ),
            const SizedBox(height: UiSpacing.standard),
            Text(
              l10n.subscriptionTitle,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: UiSpacing.compact),
            Text(
              l10n.subscriptionSubtitle,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: UiSpacing.section),
            const _BenefitsList(),
            const SizedBox(height: UiSpacing.section),
            _packages.when(
              loading: () => SizedBox(
                height: 120,
                child: Center(
                  child: Semantics(
                    label: l10n.subscriptionLoadingPackages,
                    child: const CircularProgressIndicator(),
                  ),
                ),
              ),
              error: (_, __) => _StatusMessage(
                message: l10n.subscriptionPackagesError,
                onRetry: _loadPackages,
              ),
              data: (packages) {
                if (packages.isEmpty) {
                  return _StatusMessage(
                    message: l10n.subscriptionPackagesUnavailable,
                    onRetry: _loadPackages,
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: packages.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: UiSpacing.related),
                  itemBuilder: (context, index) {
                    final package = packages[index];
                    return _PackageOption(
                      package: package,
                      duration: _durationLabel(l10n, package),
                      selected:
                          package.identifier == _selectedPackage?.identifier,
                      onTap: () => setState(() {
                        _selectedPackage = package;
                        _purchaseMessage = null;
                        _purchaseMessageIsError = false;
                      }),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: UiSpacing.standard),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: VidKitColors.navy,
                  foregroundColor: Colors.white,
                ),
                onPressed: _selectedPackage == null || _isPurchasing
                    ? null
                    : _purchase,
                child: _isPurchasing
                    ? Semantics(
                        label: l10n.subscriptionPurchase,
                        liveRegion: true,
                        child: const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : Text(l10n.subscriptionPurchase),
              ),
            ),
            if (_purchaseMessage case final message?) ...[
              const SizedBox(height: UiSpacing.compact),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _purchaseMessageIsError
                        ? colors.error
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            if (subscription.isPro && activeStatus != null) ...[
              const SizedBox(height: UiSpacing.compact),
              Text(
                activeStatus,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              if (subscription.hasActiveRecurringSubscription)
                TextButton.icon(
                  onPressed: _isManagingSubscription
                      ? null
                      : _manageSubscription,
                  icon: _isManagingSubscription
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.open_in_new, size: 18),
                  label: Text(l10n.subscriptionManage),
                ),
            ],
            if (!subscription.isPro) ...[
              const SizedBox(height: UiSpacing.compact),
              if (subscription.hasVideoProPass)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: UiSpacing.compact,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: colors.primary,
                        size: 18,
                      ),
                      const SizedBox(width: UiSpacing.compact),
                      Flexible(
                        child: Text(
                          l10n.subscriptionRewardedPassReady,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                )
              else
                TextButton.icon(
                  onPressed: _isWatchingRewardedAd ? null : _watchRewardedAd,
                  icon: _isWatchingRewardedAd
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.ondemand_video, size: 18),
                  label: Text(
                    _isWatchingRewardedAd
                        ? l10n.subscriptionRewardedWatching
                        : l10n.subscriptionRewardedWatch,
                  ),
                ),
              const SizedBox(height: UiSpacing.compact),
              Text(
                l10n.subscriptionRewardedScope,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (billingDisclosure != null) ...[
              const SizedBox(height: UiSpacing.compact),
              Text(
                billingDisclosure,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: UiSpacing.compact),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 4,
              children: [
                TextButton(
                  onPressed: _isRestoring ? null : _restorePurchases,
                  child: Text(
                    _isRestoring
                        ? l10n.subscriptionLoadingPackages
                        : l10n.subscriptionRestore,
                  ),
                ),
                TextButton(
                  onPressed: () => LegalComplianceService.instance
                      .showTermsOfService(context),
                  child: Text(l10n.subscriptionTerms),
                ),
                TextButton(
                  onPressed: () => LegalComplianceService.instance
                      .showPrivacyPolicy(context),
                  child: Text(l10n.subscriptionPrivacy),
                ),
              ],
            ),
            if (_restoreMessage case final message?) ...[
              const SizedBox(height: UiSpacing.compact),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _restoreMessageIsError
                        ? colors.error
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            const SizedBox(height: UiSpacing.compact),
          ],
        ),
      ),
    );
  }

  String _billingDisclosure(AppLocalizations l10n, Package package) {
    final price = package.storeProduct.priceString;
    return switch (_purchaseType(package)) {
      _PackagePurchaseType.recurring => l10n.subscriptionRecurringDisclosure(
        price,
        _durationLabel(l10n, package),
      ),
      _PackagePurchaseType.prepaid => l10n.subscriptionPrepaidDisclosure(
        price,
        _durationLabel(l10n, package),
      ),
      _PackagePurchaseType.lifetime => l10n.subscriptionLifetimeDisclosure(
        price,
      ),
      _PackagePurchaseType.unknown => l10n.subscriptionStoreDisclosure(price),
    };
  }

  _PackagePurchaseType _purchaseType(Package package) {
    final product = package.storeProduct;
    if (package.packageType == PackageType.lifetime) {
      return _PackagePurchaseType.lifetime;
    }
    if (product.productCategory == ProductCategory.nonSubscription) {
      return _PackagePurchaseType.unknown;
    }
    if (product.defaultOption?.isPrepaid == true) {
      return _PackagePurchaseType.prepaid;
    }
    if (product.productCategory == ProductCategory.subscription ||
        product.subscriptionPeriod != null ||
        product.defaultOption != null) {
      return _PackagePurchaseType.recurring;
    }
    return _PackagePurchaseType.unknown;
  }

  String _durationLabel(AppLocalizations l10n, Package package) {
    if (_purchaseType(package) == _PackagePurchaseType.lifetime) {
      return l10n.subscriptionDurationLifetime;
    }

    final androidPeriod = package.storeProduct.defaultOption?.billingPeriod;
    if (androidPeriod != null) {
      return _periodLabel(l10n, androidPeriod.value, androidPeriod.unit);
    }

    final iso8601 = package.storeProduct.subscriptionPeriod;
    final match = iso8601 == null
        ? null
        : RegExp(r'^P(\d+)([DWMY])$').firstMatch(iso8601);
    final value = match == null ? null : int.tryParse(match.group(1)!);
    if (value == null) return l10n.subscriptionDurationUnknown;

    final unit = switch (match!.group(2)) {
      'D' => PeriodUnit.day,
      'W' => PeriodUnit.week,
      'M' => PeriodUnit.month,
      'Y' => PeriodUnit.year,
      _ => PeriodUnit.unknown,
    };
    return _periodLabel(l10n, value, unit);
  }

  String _periodLabel(AppLocalizations l10n, int value, PeriodUnit unit) {
    return switch (unit) {
      PeriodUnit.day => l10n.subscriptionPeriodDays(value),
      PeriodUnit.week => l10n.subscriptionPeriodWeeks(value),
      PeriodUnit.month => l10n.subscriptionPeriodMonths(value),
      PeriodUnit.year => l10n.subscriptionPeriodYears(value),
      PeriodUnit.unknown => l10n.subscriptionDurationUnknown,
    };
  }
}

class _BenefitsList extends StatelessWidget {
  const _BenefitsList();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final benefits = [
      l10n.subscriptionBenefitNoAds,
      l10n.subscriptionBenefit4k,
      l10n.subscriptionBenefitBatchDownloads,
      l10n.subscriptionBenefitFastDownloads,
    ];

    return Container(
      key: const ValueKey('subscription-benefits-card'),
      padding: const EdgeInsets.all(UiSpacing.standard),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(UiRadius.overlay),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          for (var index = 0; index < benefits.length; index++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: UiSpacing.compact),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: VidKitColors.success,
                    size: 20,
                  ),
                  const SizedBox(width: UiSpacing.related),
                  Expanded(
                    child: Text(
                      benefits[index],
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            if (index != benefits.length - 1)
              Divider(color: colors.outlineVariant, height: 1),
          ],
        ],
      ),
    );
  }
}

class _PackageOption extends StatelessWidget {
  const _PackageOption({
    required this.package,
    required this.duration,
    required this.selected,
    required this.onTap,
  });

  final Package package;
  final String duration;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: '$duration, ${package.storeProduct.priceString}',
      child: Material(
        key: ValueKey('subscription-package-${package.identifier}'),
        color: selected ? VidKitColors.proSurface : colorScheme.surface,
        borderRadius: BorderRadius.circular(UiRadius.overlay),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(UiRadius.overlay),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.all(UiSpacing.standard),
            decoration: BoxDecoration(
              border: Border.all(
                color: selected ? VidKitColors.pro : colorScheme.outlineVariant,
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(UiRadius.overlay),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected
                      ? VidKitColors.proDark
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: UiSpacing.related),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(duration, style: textTheme.titleMedium),
                      const SizedBox(height: UiSpacing.compact),
                      Text(
                        package.storeProduct.priceString,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: UiSpacing.standard),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: UiSpacing.compact),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: UiSpacing.related),
            OutlinedButton(
              onPressed: onRetry,
              child: Text(l10n.subscriptionRetry),
            ),
          ],
        ),
      ),
    );
  }
}

