import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// Legal Compliance Service
/// 
/// Handles YouTube blocking, copyright notices, and legal requirements
class LegalComplianceService {
  static LegalComplianceService? _instance;
  static LegalComplianceService get instance {
    _instance ??= LegalComplianceService._();
    return _instance!;
  }

  LegalComplianceService._();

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
    // These are handled in backend extractor, not here
  };

  /// Check if URL should be blocked for navigation
  bool shouldBlockNavigation(String url) {
    try {
      final uri = Uri.parse(url);
      final host = uri.host.toLowerCase();
      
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
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFF3B30).withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.block,
                color: Color(0xFFFF3B30),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Cannot Access YouTube',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Due to Google\'s Terms of Service and Play Store policies, VideoDowload cannot access or download content from YouTube.',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            SizedBox(height: 16),
            Text(
              'Alternative options:',
              style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            _BulletPoint('Use YouTube Premium for offline viewing'),
            _BulletPoint('Use YouTube Music for audio downloads'),
            _BulletPoint('Browse other supported platforms'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Got it',
              style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // COPYRIGHT DISCLAIMER
  // ==========================================

  static const String copyrightDisclaimer = '''
Copyright Disclaimer

VideoDowload is a tool for downloading videos you have legitimate access to. 
Users are solely responsible for ensuring they have the right to download and 
store any content accessed through this app.

• Do not download copyrighted content without permission
• Respect creators' rights and Terms of Service of each platform
• This app is for personal, non-commercial use only
• We do not host, store, or distribute any copyrighted content

By using this app, you agree to comply with all applicable copyright laws 
and the Terms of Service of websites you visit.
''';

  static const String shortCopyrightNotice = 
    'Download only content you have rights to. Respect copyright laws.';

  /// Show copyright disclaimer dialog
  Future<void> showCopyrightDisclaimer(BuildContext context) async {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(
          children: [
            Icon(Icons.copyright, color: Color(0xFFF59E0B), size: 24),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Copyright Notice',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            copyrightDisclaimer,
            style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'I Understand',
              style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // LEGAL SCREENS FOR ONBOARDING
  // ==========================================

  /// Terms of Service content
  static const String termsOfService = '''
Terms of Service

Last updated: 2026-07-19

1. ACCEPTANCE
By using VideoDowload, you agree to these Terms. If you disagree, do not use the app.

2. LICENSE
We grant you a limited, non-exclusive, non-transferable license to use the app for personal, non-commercial purposes.

3. USER RESPONSIBILITIES
• You are solely responsible for content you download
• You must have legal rights to download and store content
• You must not violate any website's Terms of Service
• You must comply with all applicable copyright laws

4. PROHIBITED USE
• Downloading copyrighted content without authorization
• Circumventing technological protection measures
• Redistributing downloaded content commercially
• Using the app for any illegal activity

5. NO WARRANTY
The app is provided "as is" without warranties of any kind.

6. LIMITATION OF LIABILITY
We are not liable for any damages arising from your use of the app.

7. TERMINATION
We may terminate your access if you violate these Terms.

8. GOVERNING LAW
These Terms are governed by the laws of Vietnam.

9. CONTACT
For questions: support@videodownload.app
''';

  /// Privacy Policy content
  static const String privacyPolicy = '''
Privacy Policy

Last updated: 2026-07-19

1. DATA WE COLLECT
• No personal information (name, email, phone)
• No account required
• Crash logs (Firebase Crashlytics - anonymized)
• Usage analytics (Firebase Analytics - aggregated)
• Local data only (downloads, history, bookmarks)

2. DATA STORAGE
• All your data stays on YOUR device
• SQLite database for downloads/history
• AES-256 encrypted vault (optional)
• No cloud sync unless you explicitly enable

3. NETWORK REQUESTS
• Only when you initiate a download
• Backend receives only the URL (no cookies, no tokens)
• HTTPS enforced

4. THIRD PARTY SERVICES
• Firebase (Crashlytics, Analytics, App Check)
• AdMob (advertising)
• RevenueCat (subscriptions)
• See their privacy policies

5. YOUR RIGHTS
• Delete app = delete all your data
• No data export needed (already on device)
• Opt-out: disable analytics in Settings

6. CHILDREN'S PRIVACY
App not intended for users under 13.

7. CHANGES
We'll notify via app update.

8. CONTACT
privacy@videodownload.app
''';

  /// Show Terms of Service
  Future<void> showTermsOfService(BuildContext context) async {
    return _showLegalDialog(context, 'Terms of Service', termsOfService);
  }

  /// Show Privacy Policy
  Future<void> showPrivacyPolicy(BuildContext context) async {
    return _showLegalDialog(context, 'Privacy Policy', privacyPolicy);
  }

  Future<void> _showLegalDialog(BuildContext context, String title, String content) async {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Text(content, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close', style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

// Helper widget
class _BulletPoint extends StatelessWidget {
  final String text;
  const _BulletPoint(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: Color(0xFF06B6D4), fontSize: 14)),
          Expanded(child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 13))),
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
