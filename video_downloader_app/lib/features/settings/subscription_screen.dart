import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';

class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  bool _isLoading = false;

  Future<void> _purchase() async {
    setState(() => _isLoading = true);
    final purchaseService = ref.read(purchaseServiceProvider);
    final offerings = await purchaseService.getOfferings();
    
    if (offerings.isNotEmpty) {
      final success = await purchaseService.purchasePackage(offerings.first);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thành công! Bạn đã nâng cấp lên tài khoản Pro.')),
        );
        Navigator.of(context).pop();
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không tìm thấy gói cước nào.')),
        );
      }
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24), // Dark background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white70),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              // Badge Icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium,
                  color: Color(0xFF3B82F6),
                  size: 56,
                ),
              ),
              const SizedBox(height: 16),
              
              const Text(
                'BẮT ĐẦU NHƯ MỘT CHUYÊN GIA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              
              const Text(
                'Mở Khóa Tất Cả Tính Năng',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              
              // Comparison Table Header
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(''),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'CAO CẤP',
                        style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'CƠ BẢN',
                        style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Features list
              _buildFeatureRow(Icons.compress, 'Nén Chuyển Đổi', true, true),
              _buildFeatureRow(Icons.movie_edit, 'Biên tập video', true, false),
              _buildFeatureRow(Icons.edit_document, 'Chỉnh sửa nhóm', true, false),
              _buildFeatureRow(Icons.headset_mic, 'Hỗ trợ khách hàng VIP', true, false),
              _buildFeatureRow(Icons.music_off, 'Xóa Quảng cáo', true, false),
              
              const Spacer(),
              
              const Text(
                '356.000 đ/tuần sau 3 ngày dùng thử MIỄN PHÍ',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  onPressed: _isLoading ? null : _purchase,
                  child: _isLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text(
                          'BẮT ĐẦU DÙNG THỬ MIỄN PHÍ',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              
              const Text(
                'Gói đăng ký được tính phí sau khi hết kỳ dùng thử và sẽ tự động gia hạn. Bạn có thể huỷ gói đăng ký bất cứ khi nào sau khi hết kỳ dùng thử để tránh bị thu phí.',
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 10,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String title, bool isPremiumHas, bool isBasicHas) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Row(
              children: [
                Icon(icon, color: const Color(0xFF3B82F6), size: 20),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Icon(
              isPremiumHas ? Icons.check : Icons.remove,
              color: const Color(0xFF3B82F6),
              size: 20,
            ),
          ),
          Expanded(
            flex: 2,
            child: Icon(
              isBasicHas ? Icons.check : Icons.remove,
              color: const Color(0xFF3B82F6),
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
