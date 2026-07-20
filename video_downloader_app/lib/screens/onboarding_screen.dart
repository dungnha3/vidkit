import 'package:flutter/gestures.dart';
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
        _buildFeaturesPage(),
        if (!widget.isTutorialOnly) _buildFreeTrialPage(),
      ],
      onDone: () => _onOnboardingComplete(context),
      onSkip: () {
        if (widget.isTutorialOnly) {
          Navigator.of(context).pop();
        } else {
          _introKey.currentState?.animateScroll(2); // jump directly to trial
        }
      },
      showSkipButton: true,
      skip: const Text('Bỏ qua', style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold)),
      next: const Icon(Icons.arrow_forward, color: Color(0xFF06B6D4)),
      done: const Text('Bắt đầu', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF06B6D4))),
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
      // Fix: ensure footer doesn't overlap content on web
      safeAreaList: const [false, false, false, false],
      controlsPadding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
      dotsContainerDecorator: const ShapeDecoration(
        color: Color(0xFF0B0F19),
        shape: RoundedRectangleBorder(),
      ),
    );
  }

  PageViewModel _buildWelcomePage() {
    return PageViewModel(
      title: 'Chào mừng tới VideoDowload',
      body: 'Trình duyệt web kiêm tải video tất-cả-trong-một.\nDuyệt web an toàn, tự động bắt link và tải file cực nhanh.',
      image: Center(
        child: Container(
          width: 180,
          height: 180,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFF3B30), Color(0xFF06B6D4)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.video_library, size: 90, color: Colors.white),
        ),
      ),
      decoration: _getPageDecoration(),
    );
  }

  PageViewModel _buildFeaturesPage() {
    return PageViewModel(
      title: '🎯 Tính năng nổi bật',
      bodyWidget: Column(
        children: [
          _buildFeatureCard(
            icon: Icons.auto_awesome,
            title: 'Tự động bắt link video',
            description: 'Duyệt web bất kỳ, video vừa phát app sẽ tự bắt link tải cho bạn.',
            color: const Color(0xFF06B6D4),
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            icon: Icons.block,
            title: 'Chặn quảng cáo (AdBlock)',
            description: 'Trình duyệt tích hợp sẵn AdBlock giúp lướt web mượt mà, sạch sẽ.',
            color: const Color(0xFFFF3B30),
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            icon: Icons.lock,
            title: 'Thư mục bảo mật (Vault)',
            description: 'Mã hóa và cất giấu các video nhạy cảm an toàn tuyệt đối.',
            color: const Color(0xFF10B981),
          ),
        ],
      ),
      decoration: _getPageDecoration(),
    );
  }

  PageViewModel _buildFreeTrialPage() {
    return PageViewModel(
      title: '🎁 Dùng thử Pro miễn phí',
      bodyWidget: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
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
                  'Miễn phí ${MonetizationConfig.freeTrialDays} ngày trải nghiệm',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Mở khóa toàn bộ tính năng giới hạn',
                  style: TextStyle(fontSize: 14, color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildProFeatureList(),
          const SizedBox(height: 20),
          _buildTermsCheckbox(),
          const SizedBox(height: 12),
          const Text(
            'Sau 7 ngày, bạn có thể đăng ký Pro hoặc tiếp tục dùng bản Free',
            style: TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 72), // space for IntroductionScreen nav bar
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
      'Không giới hạn số Tab duyệt',
      'Tải video chất lượng cao lên tới 4K',
      'Tải nhanh đa luồng (Tốc độ x8)',
      'Truy cập Thư mục Bảo mật (Vault)',
      'Tính năng Batch Grabber tải hàng loạt',
      'Không có quảng cáo làm phiền',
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
      crossAxisAlignment: CrossAxisAlignment.center,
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
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 12, color: Colors.white70),
              children: [
                const TextSpan(text: 'Tôi đồng ý với '),
                TextSpan(
                  text: 'Điều khoản Dịch vụ',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF06B6D4),
                    decoration: TextDecoration.underline,
                    decorationColor: Color(0xFF06B6D4),
                  ),
                  recognizer: TapGestureRecognizer()
                    ..onTap = () => _showLegalDialog(
                          context: context,
                          title: 'Điều khoản Dịch vụ',
                          content: _termsContent,
                        ),
                ),
                const TextSpan(text: ' và '),
                TextSpan(
                  text: 'Chính sách Bảo mật',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF06B6D4),
                    decoration: TextDecoration.underline,
                    decorationColor: Color(0xFF06B6D4),
                  ),
                  recognizer: TapGestureRecognizer()
                    ..onTap = () => _showLegalDialog(
                          context: context,
                          title: 'Chính sách Bảo mật',
                          content: _privacyContent,
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showLegalDialog({
    required BuildContext context,
    required String title,
    required String content,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white54),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.55,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Text(
                  content,
                  style: const TextStyle(fontSize: 13, color: Colors.white70, height: 1.6),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 0, 12, 12),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Đóng', style: TextStyle(color: Color(0xFF06B6D4))),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _termsContent = '''
Điều khoản Sử dụng Dịch vụ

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

Linh hệ: support@videodowload.app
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

Linh hệ: privacy@videodowload.app
''';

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
      // Fix: push content up so footer bar doesn't overlap
      footerPadding: EdgeInsets.only(bottom: 8),
      bodyPadding: EdgeInsets.only(bottom: 72),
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
          content: Text('Vui lòng đồng ý với Điều khoản Dịch vụ để tiếp tục'),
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
            '🎉 Đã kích hoạt ${MonetizationConfig.freeTrialDays} ngày dùng thử Pro! Tận hưởng trọn vẹn mọi tính năng cao cấp.',
          ),
          backgroundColor: const Color(0xFF10B981),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }
}
