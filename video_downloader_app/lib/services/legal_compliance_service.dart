import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/settings_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

/// Legal Compliance Service
///
/// Handles YouTube blocking, copyright notices, and legal requirements
class LegalComplianceService {
  LegalComplianceService._();
  static LegalComplianceService? _instance;
  static LegalComplianceService get instance {
    _instance ??= LegalComplianceService._();
    return _instance!;
  }

  // ==========================================
  // YOUTUBE & RESTRICTED DOMAINS
  // ==========================================

  /// Domains that must be blocked (Play Store policy)
  static const Set<String> _blockedDomains = {
    // YouTube
    'youtube.com',
    'www.youtube.com',
    'm.youtube.com',
    'youtu.be',
    'www.youtu.be',
    'music.youtube.com',
    'studio.youtube.com',
    'tv.youtube.com',

    // YouTube embedded
    'youtube-nocookie.com',
    'www.youtube-nocookie.com',

    // Other major platforms with strict ToS
    // Note: We allow browsing but block download extraction
  };

  /// Check if URL should be blocked for navigation
  bool shouldBlockNavigation(String url) {
    try {
      final uri = Uri.parse(url);
      final host = uri.host.toLowerCase().replaceAll(RegExp(r'\.+$'), '');
      if (host.isEmpty) return false;

      // Check exact match
      if (_blockedDomains.contains(host)) {
        return true;
      }

      // Check subdomains
      for (final blocked in _blockedDomains) {
        if (host.endsWith('.$blocked') || host == blocked) {
          return true;
        }
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get blocked domains list (for UI display)
  Set<String> get blockedDomains => _blockedDomains;

  /// Show YouTube blocked dialog
  Future<void> showYouTubeBlockedDialog(BuildContext context) async {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(UiSpacing.section),
        shape: _legalDialogShape,
        scrollable: true,
        title: _LegalDialogTitle(
          icon: Icons.block,
          iconColor: colors.error,
          title: l10n?.legalNoYtTitle ?? 'YouTube Not Supported',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.legalNoYtDesc ??
                  'Due to Google Terms of Service and Play Store policies, downloading from YouTube is not supported.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: UiSpacing.standard),
            Text(
              l10n?.legalNoYtAlternativesTitle ?? 'Official alternatives',
              style: textTheme.titleSmall?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: UiSpacing.compact),
            _LegalBulletPoint(
              l10n?.legalNoYtAlternativePremium ??
                  'Use YouTube Premium for official offline viewing',
            ),
            _LegalBulletPoint(
              l10n?.legalNoYtAlternativeMusic ??
                  'Use YouTube Music for offline music',
            ),
            _LegalBulletPoint(
              l10n?.legalNoYtAlternativeSites ??
                  'Download from other supported websites',
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n?.legalGotIt ?? 'I Understand'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // COPYRIGHT DISCLAIMER
  // ==========================================

  static const String copyrightDisclaimer = '''
VidKit helps you download content available through sites you visit. Download only content that you created or own, that is in the public domain, or that you are otherwise authorized to download.

You are responsible for respecting copyright, other intellectual-property rights, applicable law, and each source site's terms. Do not bypass access controls or technological protection measures. Detection by the app does not mean a download is authorized, and NLTD Studio does not host source-site content.

To report suspected infringement connected with VidKit, email support@nltdstudio.com with your contact details, the protected work, the URL or app location, why the use is unauthorized, a statement that the report is accurate and you are authorized to submit it, and your signature. We may request more information and take appropriate action. Send removal requests for content hosted by another website to that website or its provider as well.
''';

  static const String shortCopyrightNotice =
      'Download only content you have rights to. Respect copyright laws.';

  /// Show copyright disclaimer dialog
  Future<void> showCopyrightDisclaimer(BuildContext context) async {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(UiSpacing.section),
        shape: _legalDialogShape,
        title: _LegalDialogTitle(
          icon: Icons.copyright,
          iconColor: colors.tertiary,
          title:
              AppLocalizations.of(context)?.legalCopyrightNoticeTitle ??
              'Copyright Notice',
        ),
        content: SingleChildScrollView(
          child: Text(
            copyrightDisclaimer,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              AppLocalizations.of(context)?.legalGotIt ?? 'I Understand',
            ),
          ),
        ],
      ),
    );
  }

  /// Check if user has consented to copyright notice, otherwise show consent dialog once
  Future<bool> checkAndShowCopyrightConsent(BuildContext context) async {
    final accepted = await SettingsService.isCopyrightAccepted();
    if (accepted) return true;
    if (!context.mounted) return false;

    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final agreed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(UiSpacing.section),
        shape: _legalDialogShape,
        scrollable: true,
        title: _LegalDialogTitle(
          icon: Icons.copyright,
          iconColor: colors.tertiary,
          title: l10n?.legalCopyrightTitle ?? 'Copyright Confirmation',
        ),
        content: Text(
          l10n?.legalCopyrightDesc ??
              'Confirm that you created or own the selected content, it is in the public domain, or you are otherwise authorized to download it. You are responsible for respecting copyright and the source site\'s terms.',
          style: textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n?.legalDecline ?? 'Decline'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n?.legalAgree ?? 'Agree'),
          ),
        ],
      ),
    );

    if (agreed == true) {
      await SettingsService.setCopyrightAccepted(true);
      return true;
    }
    return false;
  }

  // ==========================================
  // LEGAL SCREENS FOR ONBOARDING
  // ==========================================

  /// Terms of Use content
  static const String termsOfService = '''
Last updated: August 21, 2026

1. AGREEMENT AND LICENSE
VidKit - Video Downloader & Tool is published by NLTD Studio. By using VidKit, you agree to these Terms and the Privacy Policy. We grant you a limited, revocable, non-exclusive license for personal, lawful use.

2. DOWNLOADS AND PROHIBITED USE
Download only content that you created or own, that is in the public domain, or that you are otherwise authorized to download. You are responsible for copyright, privacy, applicable law, and source-site terms. Do not bypass access controls, distribute content unlawfully, interfere with services, or use VidKit for illegal activity. Detection by the app does not grant rights to content.

3. PURCHASES
Your app store shows and confirms prices, billing periods, trials, and features before purchase. Subscriptions renew automatically until canceled through the purchasing store account. Cancel before the store's renewal date to avoid the next charge; deleting the app does not cancel. Cancellation stops future renewal but is not a refund request. Refunds follow the store's rules.

A one-time or lifetime product, when offered, does not auto-renew. It provides the entitlement shown at checkout, subject to store restoration rules and continued availability of VidKit and required third-party services; it is not a promise that every feature or service will exist forever. RevenueCat helps validate and restore entitlements but does not process your payment.

4. THIRD-PARTY SERVICES AND PRIVACY
Websites, stores, ads, Firebase, RevenueCat, and other providers have their own terms and policies. Features may change when those services change. See the Privacy Policy for data practices.

5. INTELLECTUAL-PROPERTY REPORTS
Email support@nltdstudio.com with your contact details, the protected work, the URL or app location, why the use is unauthorized, a statement that the information is accurate and you are authorized to submit it, and your signature. We may request more information and take appropriate action. NLTD Studio does not host source-site content, so removal requests should also be sent to the hosting site or provider.

6. AVAILABILITY AND LIABILITY
To the extent permitted by law, VidKit is provided "as is" and "as available." We do not guarantee that every site or format works or that detected content is authorized. Nothing here excludes mandatory consumer rights or liability that cannot legally be excluded.

7. CHANGES, LAW, AND CONTACT
We may update these Terms with a revised date. Vietnam law governs, without removing mandatory protections that apply where you live. Questions: support@nltdstudio.com.
''';

  /// Privacy Policy content
  static const String privacyPolicy = '''
Last updated: August 21, 2026

1. ON-DEVICE DATA
VidKit does not require an NLTD Studio account. Browsing data, bookmarks, download records, downloaded files, settings, and Vault content are handled on your device. Automatic clipboard link detection is enabled by default and reads clipboard text locally when the app resumes; you can disable it in Settings. The app does not send clipboard content as analytics. Vault files use local AES-256-GCM encryption with platform-protected keys. NLTD Studio cannot recover a lost Vault PIN or key.

2. NETWORK AND THIRD PARTIES
VidKit is not offline-only. Websites, content-delivery and network providers receive requests needed to browse and download, including URLs, IP addresses, cookies, and device/browser details. The app also uses Firebase, Google AdMob and its consent platform, app stores, and RevenueCat.

Firebase Analytics and Crashlytics collection is off unless you enable diagnostic sharing. When enabled, Google may process app/device information, usage events, and crash details. Remote Config fetches only after that consent. Firebase App Check separately processes integrity tokens and request metadata to protect Firebase resources.

AdMob may process advertising identifiers, consent choices, device/app data, ad interactions, IP address, and fraud-prevention signals. Stores and RevenueCat may process purchase, product, transaction, account/app-user, device, and entitlement information. NLTD Studio does not receive full payment-card details.

3. YOUR CONTROLS AND RETENTION
You can disable diagnostic sharing and optional clipboard detection in Settings, clear browser data, delete local files and Vault items, use device advertising controls, and manage purchases in your store account. Local data remains until you clear it or delete app data, although device backups may behave differently. Providers retain their data under their own policies.

4. OTHER INFORMATION
We do not sell the contents of your downloads, Vault, browsing history, or clipboard. No security measure is perfect. VidKit is not directed to children under 13. We may update this policy with a revised date.

Privacy questions: support@nltdstudio.com.
''';

  /// Show Terms of Service
  Future<void> showTermsOfService(BuildContext context) async {
    final title =
        AppLocalizations.of(context)?.legalTermsTitle ?? 'Terms of Use';
    return _showLegalDialog(
      context,
      title,
      termsOfService,
      icon: Icons.article_outlined,
    );
  }

  /// Show Privacy Policy
  Future<void> showPrivacyPolicy(BuildContext context) async {
    final title =
        AppLocalizations.of(context)?.legalPrivacyTitle ?? 'Privacy Policy';
    return _showLegalDialog(
      context,
      title,
      privacyPolicy,
      icon: Icons.privacy_tip_outlined,
    );
  }

  Future<void> _showLegalDialog(
    BuildContext context,
    String title,
    String content, {
    required IconData icon,
  }) async {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(UiSpacing.section),
        shape: _legalDialogShape,
        title: _LegalDialogTitle(
          icon: icon,
          iconColor: colors.primary,
          title: title,
        ),
        content: SingleChildScrollView(
          child: Text(
            content,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(AppLocalizations.of(context)?.legalClose ?? 'Close'),
          ),
        ],
      ),
    );
  }
}

final RoundedRectangleBorder _legalDialogShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(UiRadius.large),
);

class _LegalDialogTitle extends StatelessWidget {
  const _LegalDialogTitle({
    required this.icon,
    required this.iconColor,
    required this.title,
  });

  final IconData icon;
  final Color iconColor;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(UiRadius.card),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: iconColor, size: 24),
        ),
        const SizedBox(width: UiSpacing.related),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LegalBulletPoint extends StatelessWidget {
  const _LegalBulletPoint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: UiSpacing.compact),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(Icons.check_circle, color: colors.primary, size: 18),
          ),
          const SizedBox(width: UiSpacing.compact),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// WEBVIEW INTEGRATION
// ==========================================

/// Mixin to add legal compliance to BrowserScreen
mixin LegalComplianceMixin<T extends StatefulWidget> on State<T> {
  final LegalComplianceService _legal = LegalComplianceService.instance;

  /// Call in shouldOverrideUrlLoading
  NavigationActionPolicy checkLegalCompliance(NavigationAction action) {
    final url = action.request.url?.toString() ?? '';

    if (_legal.shouldBlockNavigation(url)) {
      // Show dialog after navigation is cancelled
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _legal.showYouTubeBlockedDialog(context);
        }
      });
      return NavigationActionPolicy.CANCEL;
    }

    return NavigationActionPolicy.ALLOW;
  }
}
