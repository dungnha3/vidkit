import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';

// FIXED: Renamed to match the new design focus
class OnboardingData {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  OnboardingData({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // FIXED: Updated content to focus on core values (Find, Download, Secure)
  final List<OnboardingData> _slides = [
    OnboardingData(
      title: 'Find Any Video Online',
      description: 'Browse any site. Our engine will detect downloadable media for you automatically.',
      icon: Icons.travel_explore_rounded,
      color: const Color(0xFF06B6D4), // secondary color
    ),
    OnboardingData(
      title: 'Download in One Tap',
      description: 'Choose your preferred quality, rename the file, and download. It all runs in the background.',
      icon: Icons.download_for_offline_rounded,
      color: const Color(0xFF22C55E), // success color
    ),
    OnboardingData(
      title: 'Keep It Private & Secure',
      description: 'Lock your personal videos in a secure vault, protected by your PIN or biometrics.',
      icon: Icons.verified_user_rounded,
      color: const Color(0xFFF59E0B), // warning color
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      // Done, proceed to app
      ref.read(onboardingCompletedProvider.notifier).setCompleted(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // FIXED: Use dark theme consistent with the rest of the app
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19), // background color
      body: SafeArea(
        child: Column(
          children: [
            // FIXED: Removed the skip button to encourage users to see value props
            const SizedBox(height: 56), // Placeholder for button space

            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                itemCount: _slides.length,
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: slide.color.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            slide.icon,
                            size: 100,
                            color: slide.color,
                          ),
                        ),
                        const SizedBox(height: 48),
                        Text(
                          slide.title,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFF9FAFB), // textPrimary
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          slide.description,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFFA8B0BA), // textSecondary
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Page Indicators
                  Row(
                    children: List.generate(
                      _slides.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? _slides[_currentPage].color
                              : const Color(0xFF293244), // border color
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  // Next/Get Started Button
                  ElevatedButton(
                    onPressed: _onNext,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _slides[_currentPage].color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 4,
                      shadowColor: _slides[_currentPage].color.withOpacity(0.4),
                    ),
                    child: Text(
                      _currentPage == _slides.length - 1 ? 'GET STARTED' : 'NEXT',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
