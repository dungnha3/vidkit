import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:introduction_screen/introduction_screen.dart';
import '../providers/app_providers.dart';
import '../providers/subscription_provider.dart';
import '../config/monetization_config.dart';

/// IMPROVED Onboarding Screen with Interactive Tutorial
class OnboardingScreen extends ConsumerStatefulWidget {
  final bool isTutorialOnly;
  const OnboardingScreen({super.key, this.isTutorialOnly = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _introKey = GlobalKey<IntroductionScreenState>();
  bool _agreedToTerms = false;

  @override
  void initState() {
    super.initState();
    if (widget.isTutorialOnly) {
      _agreedToTerms = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return IntroductionScreen(
      key: _introKey,
      pages: [
        _buildWelcomePage(),
        _buildSmartDetectionPage(),
        _buildSecurityPage(),
        _buildMultiTabPage(),
        if (!widget.isTutorialOnly) _buildFreeTrialPage(),
      ],
      onDone: () => _onOnboardingComplete(context),
      onSkip: () {
        if (widget.isTutorialOnly) {
          Navigator.of(context).pop();
        } else {
          _introKey.currentState?.animateScroll(4);
        }
      },
      showSkipButton: true,
      skip: const Text('Skip', style: TextStyle(color: Color(0xFF06B6D4))),
      next: const Icon(Icons.arrow_forward, color: Color(0xFF06B6D4)),
      done: const Text('Start', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF06B6D4))),
      dotsDecorator: DotsDecorator(
        size: const Size.square(10.0),
        activeSize: const Size(20.0, 10.0),
        activeColor: const Color(0xFF06B6D4),
        color: Colors.grey,
        spacing: const EdgeInsets.symmetric(horizontal: 3.0),
        activeShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25.0),
        ),
      ),
      globalBackgroundColor: const Color(0xFF0B0F19),
    );
  }

  PageViewModel _buildWelcomePage() {
    return PageViewModel(
      title: 'Welcome to VideoDowload',
      body: 'Your all-in-one browser and video downloader.\n\nBrowse, detect, and download videos with ease.',
      image: Center(
        child: Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFF3B30), Color(0xFF06B6D4)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.video_library, size: 100, color: Colors.white),
        ),
      ),
      decoration: _getPageDecoration(),
    );
  }

  PageViewModel _buildSmartDetectionPage() {
    return PageViewModel(
      title: '🎯 Smart Detection',
      bodyWidget: Column(
        children: [
          _buildFeatureCard(
            icon: Icons.content_paste,
            title: 'Clipboard Sniffer',
            description: 'Copy a video link anywhere, open the app, and we\'ll ask if you want to download it.',
            color: Color(0xFFFF3B30),
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            icon: Icons.auto_awesome,
            title: 'Auto-Detect',
            description: 'Browse any website. When a video plays, we\'ll show a download button automatically.',
            color: Color(0xFF06B6D4),
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            icon: Icons.share,
            title: 'Share to Download',
            description: 'Share a link from TikTok, Instagram, or Facebook directly to this app.',
            color: Color(0xFFF59E0B),
          ),
        ],
      ),
      decoration: _getPageDecoration(),
    );
  }

  PageViewModel _buildSecurityPage() {
    return PageViewModel(
      title: '🔒 Privacy & Security',
      bodyWidget: Column(
        children: [
          _buildFeatureCard(
            icon: Icons.lock,
            title: 'Secure Vault',
            description: 'Hide private videos in an encrypted vault with AES-256 military-grade encryption.',
            color: Color(0xFFFF3B30),
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            icon: Icons.fingerprint,
            title: 'PIN + Decoy',
            description: 'Create a fake PIN that opens an empty vault to protect your privacy.',
            color: Color(0xFF06B6D4),
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            icon: Icons.shield,
            title: 'No Data Collection',
            description: 'We don\'t collect your personal data. Everything stays on your device.',
            color: Color(0xFF10B981),
          ),
        ],
      ),
      decoration: _getPageDecoration(),
    );
  }

  PageViewModel _buildMultiTabPage() {
    return PageViewModel(
      title: '🌐 Powerful Browser',
      bodyWidget: Column(
        children: [
          _buildFeatureCard(
            icon: Icons.tab,
            title: 'Multi-Tab Browsing',
            description: 'Open multiple tabs just like Chrome. Free users get 3 tabs!',
            color: Color(0xFF06B6D4),
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            icon: Icons.block,
            title: 'AdBlocker',
            description: 'Built-in ad blocker removes annoying ads and speeds up page loading.',
            color: Color(0xFFFF3B30),
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            icon: Icons.hd,
            title: '1080p Downloads',
            description: 'Free users can download up to 1080p quality. Pro users get 4K!',
            color: Color(0xFFF59E0B),
          ),
        ],
      ),
      decoration: _getPageDecoration(),
    );
  }

  PageViewModel _buildFreeTrialPage() {
    return PageViewModel(
      title: '🎁 Start Your Free Trial',
      bodyWidget: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFFF3B30), Color(0xFFF59E0B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Icon(Icons.star, size: 60, color: Colors.white),
                const SizedBox(height: 16),
                Text(
                  '${MonetizationConfig.freeTrialDays} Days Free Trial',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'All Pro features unlocked',
                  style: TextStyle(fontSize: 16, color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildProFeatureList(),
          const SizedBox(height: 24),
          _buildTermsCheckbox(),
          const SizedBox(height: 12),
          const Text(
            'No credit card required • Cancel anytime',
            style: TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      decoration: _getPageDecoration(),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151B2C),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProFeatureList() {
    final features = [
      'Unlimited tabs',
      '4K video quality',
      'Fast downloads (8x speed)',
      'Secure Vault access',
      'Batch Grabber',
      'No ads',
    ];

    return Column(
      children: features.map((feature) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: Color(0xFF10B981), size: 20),
              const SizedBox(width: 12),
              Text(
                feature,
                style: const TextStyle(fontSize: 14, color: Colors.white),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTermsCheckbox() {
    return Row(
      children: [
        Checkbox(
          value: _agreedToTerms,
          onChanged: (value) {
            setState(() {
              _agreedToTerms = value ?? false;
            });
          },
          activeColor: const Color(0xFF06B6D4),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _agreedToTerms = !_agreedToTerms;
              });
            },
            child: const Text(
              'I agree to the Terms of Service and Privacy Policy',
              style: TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ),
        ),
      ],
    );
  }

  PageDecoration _getPageDecoration() {
    return const PageDecoration(
      titleTextStyle: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
      bodyTextStyle: TextStyle(fontSize: 16, color: Colors.grey),
      imagePadding: EdgeInsets.only(top: 40),
      pageColor: Color(0xFF0B0F19),
      contentMargin: EdgeInsets.symmetric(horizontal: 16),
      bodyAlignment: Alignment.topCenter,
      imageAlignment: Alignment.topCenter,
    );
  }

  Future<void> _onOnboardingComplete(BuildContext context) async {
    if (widget.isTutorialOnly) {
      Navigator.of(context).pop();
      return;
    }

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the Terms of Service to continue'),
          backgroundColor: Color(0xFFFF3B30),
        ),
      );
      return;
    }

    // Mark onboarding as completed
    await ref.read(onboardingCompletedProvider.notifier).setCompleted(true);

    // Start free trial
    final subscriptionNotifier = ref.read(subscriptionProvider.notifier);
    final success = await subscriptionNotifier.startFreeTrial();

    if (success && context.mounted) {
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '🎉 ${MonetizationConfig.freeTrialDays}-day free trial activated! Enjoy all Pro features.',
          ),
          backgroundColor: const Color(0xFF10B981),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }
}
