import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../providers/subscription_provider.dart';
import '../config/monetization_config.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final bool isTutorialOnly;
  const OnboardingScreen({super.key, this.isTutorialOnly = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _agreedToTerms = false;

  final List<OnboardingSlideData> _slides = [
    OnboardingSlideData(
      title: 'Duyệt như một trình duyệt',
      description: 'Nhập liên kết hoặc tìm kiếm video bằng trình duyệt tích hợp của chúng tôi.',
      icon: Icons.language_rounded,
      gradientColors: [Color(0xFF3B82F6), Color(0xFF06B6D4)],
    ),
    OnboardingSlideData(
      title: 'Phát video như bình thường',
      description: 'Trình phát sẽ tự động nhận diện video và hiển thị nút tải nhanh.',
      icon: Icons.play_circle_outline_rounded,
      gradientColors: [Color(0xFF8B5CF6), Color(0xFFD946EF)],
    ),
    OnboardingSlideData(
      title: 'Lưu khi bạn cần',
      description: 'Tải video của bạn xuống thiết bị với tốc độ siêu nhanh và quản lý dễ dàng.',
      icon: Icons.download_for_offline_rounded,
      gradientColors: [Color(0xFF10B981), Color(0xFF3B82F6)],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _onOnboardingComplete() async {
    if (widget.isTutorialOnly) {
      Navigator.of(context).pop();
      return;
    }

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng đồng ý với Điều khoản Dịch vụ để tiếp tục'),
          backgroundColor: Color(0xFFFF3B30),
        ),
      );
      return;
    }

    // Đánh dấu onboarding hoàn thành
    await ref.read(onboardingCompletedProvider.notifier).setCompleted(true);

    // Kích hoạt dùng thử Pro miễn phí
    final subscriptionNotifier = ref.read(subscriptionProvider.notifier);
    final success = await subscriptionNotifier.startFreeTrial();

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '🎉 Đã kích hoạt ${MonetizationConfig.freeTrialDays} ngày dùng thử Pro! Tận hưởng trọn vẹn mọi tính năng cao cấp.',
          ),
          backgroundColor: const Color(0xFF10B981),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _showTermsDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Manrope')),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(
              content,
              style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5, fontFamily: 'Manrope'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng', style: TextStyle(color: Color(0xFF4F46E5), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFF090D14), // Dark Navy sang trọng
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar (Bỏ qua)
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.centerRight,
              child: (!isLastPage)
                  ? TextButton(
                      onPressed: () {
                        _pageController.animateToPage(
                          _slides.length - 1,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: const Text(
                        'Bỏ qua',
                        style: TextStyle(color: Colors.white54, fontSize: 14, fontFamily: 'Manrope'),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

            // Slides Content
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
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Icon lớn với Gradient phát sáng
                        Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: slide.gradientColors,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: slide.gradientColors[0].withOpacity(0.3),
                                blurRadius: 30,
                                spreadRadius: 5,
                              )
                            ],
                          ),
                          child: Icon(slide.icon, size: 72, color: Colors.white),
                        ),
                        const SizedBox(height: 48),

                        // Tiêu đề Slide
                        Text(
                          slide.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Manrope',
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),

                        // Mô tả Slide
                        Text(
                          slide.description,
                          style: const TextStyle(
                            color: Colors.white64,
                            fontSize: 14,
                            height: 1.5,
                            fontFamily: 'Manrope',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Navigation & Actions Area
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Page Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _slides.length,
                      (index) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: _currentPage == index
                              ? const Color(0xFF4F46E5) // Màu Indigo figma
                              : Colors.white24,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Slide cuối cùng: Hiển thị Checkbox đồng ý điều khoản & Nút Bắt đầu duyệt web
                  if (isLastPage) ...[
                    // Checkbox điều khoản
                    Row(
                      children: [
                        Checkbox(
                          value: _agreedToTerms,
                          activeColor: const Color(0xFF4F46E5),
                          checkColor: Colors.white,
                          onChanged: (val) {
                            setState(() {
                              _agreedToTerms = val ?? false;
                            });
                          },
                        ),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              text: 'Tôi đồng ý với ',
                              style: const TextStyle(color: Colors.white54, fontSize: 12, fontFamily: 'Manrope'),
                              children: [
                                TextSpan(
                                  text: 'Điều khoản dịch vụ',
                                  style: const TextStyle(color: Color(0xFF4F46E5), fontWeight: FontWeight.bold),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () => _showTermsDialog('Điều khoản Dịch vụ', _termsContent),
                                ),
                                const TextSpan(text: ' & '),
                                TextSpan(
                                  text: 'Chính sách bảo mật',
                                  style: const TextStyle(color: Color(0xFF4F46E5), fontWeight: FontWeight.bold),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () => _showTermsDialog('Chính sách Bảo mật', _privacyContent),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Nút Bắt đầu duyệt web
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _onOnboardingComplete,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5), // Màu Indigo Figma
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Bắt đầu duyệt web',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Manrope'),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Nút Tiếp tục cho slide 1 & 2
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5), // Indigo figma
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Tiếp tục',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Manrope'),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _termsContent = '''
Điều khoản Dịch vụ

1. Chấp nhận điều khoản
Bằng cách sử dụng VideoDowload, bạn đồng ý tuân thủ các điều khoản này.

2. Mục đích sử dụng hợp pháp
Bạn chỉ được tải nội dung mà bạn có quyền tải về theo luật bản quyền tại quốc gia của bạn. Không sử dụng ứng dụng để vi phạm bản quyền.

3. Tính năng Vault
Thư mục bảo mật (Vault) được mã hóa cục bộ trên thiết bị. Chúng tôi không thể khôi phục mật khẩu nếu bạn quên.

4. Gói đăng ký
• Dùng thử miễn phí 7 ngày. Sau thời gian dùng thử, sẽ tự động chuyển sang gói trả phí nếu không hủy trước.
• Hủy bất kỳ lúc nào qua Google Play Store.

5. Giới hạn trách nhiệm
Chúng tôi không chịu trách nhiệm về nội dung người dùng tải về hoặc các thiệt hại phát sinh từ việc sử dụng sai mục đích.

6. Thay đổi điều khoản
Chúng tôi có thể cập nhật điều khoản này. Thông báo sẽ được gửi qua ứng dụng.

Liên hệ: support@videodowload.app
''';

  static const _privacyContent = '''
Chính sách Bảo mật

1. Dữ liệu lưu trữ trên thiết bị
Tất cả file tải về, lịch sử duyệt web và dữ liệu Vault được lưu cục bộ trên thiết bị của bạn. Chúng tôi không có quyền truy cập vào các dữ liệu này.

2. Vault & Mã hóa
Thư mục bảo mật sử dụng mã hóa AES-256. Mật khẩu Vault không được lưu trên server. Chúng tôi không thể khôi phục nếu bạn quên mật khẩu.

3. Dữ liệu gửi tới backend
Khi tải video, URL cần xử lý được gửi tới máy chủ trích xuất để lấy link tải thực tế. Chúng tôi không lưu lịch sử URL này.

4. Analytics & Crash Report
Chúng tôi sử dụng Firebase Analytics và Crashlytics để theo dõi lỗi và cải thiện ứng dụng. Dữ liệu này là ẩn danh.

5. Quảng cáo
Người dùng Free sẽ thấy quảng cáo từ Google AdMob. AdMob có thể sử dụng Advertising ID để hiển thị quảng cáo phù hợp.

6. Đăng ký & Thanh toán
Giao dịch được xử lý qua Google Play. Chúng tôi không lưu thông tin thẻ tín dụng.

7. Không bán dữ liệu
Chúng tôi không yêu cầu tài khoản và không bán dữ liệu cá nhân. Một số dữ liệu kỹ thuật ẩn danh có thể được xử lý bởi các dịch vụ bên thứ ba (Firebase, AdMob, RevenueCat) để cải thiện độ ổn định và thanh toán.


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
            '🎉 Đã kích hoạt ${MonetizationConfig.freeTrialDays} ngày dùng thử Pro! Tận hưởng trọn vẹn mọi tính năng cao cấp.',
          ),
          backgroundColor: const Color(0xFF10B981),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }
}
