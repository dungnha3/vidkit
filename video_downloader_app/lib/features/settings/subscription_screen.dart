import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  Future<List<Package>>? _offeringsFuture;

  @override
  void initState() {
    super.initState();
    _fetchOfferings();
  }

  void _fetchOfferings() {
    final purchaseService = ref.read(purchaseServiceProvider);
    _offeringsFuture = purchaseService.getOfferings();
  }

  Future<void> _purchase(Package package) async {
    final purchaseService = ref.read(purchaseServiceProvider);
    final success = await purchaseService.purchasePackage(package);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thành công! Bạn đã nâng cấp lên tài khoản Pro.')),
      );
      Navigator.of(context).pop();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Giao dịch thất bại hoặc đã bị hủy.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark ? const Color(0xFFF9FAFB) : Colors.black87;
    final primaryColor = isDark ? const Color(0xFFFF3B30) : const Color(0xFF1A73E8);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Nâng cấp lên bản PRO', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: onSurfaceColor),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Premium Gradient Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark 
                      ? [const Color(0xFF1E293B), const Color(0xFF0F172A)] 
                      : [const Color(0xFFE8F0FE), const Color(0xFFD2E3FC)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'ƯU ĐÃI ĐẶC BIỆT',
                      style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.5),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Mở khóa tính năng VIP',
                    style: TextStyle(color: onSurfaceColor, fontSize: 22, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Nâng tầm trải nghiệm tải xuống và lướt web của bạn',
                    style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[700], fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            
            // Premium Benefits List
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quyền lợi của bạn:',
                    style: TextStyle(color: onSurfaceColor, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildBenefitRow(context, 'Không quảng cáo', 'Trải nghiệm lướt web và tải video hoàn toàn sạch sẽ, không quảng cáo', isDark),
                  _buildBenefitRow(context, 'Tải video chất lượng 4K', 'Tải video với độ phân giải gốc đầy đủ và sắc nét nhất, lên đến 4K', isDark),
                  _buildBenefitRow(context, 'Thư mục bảo mật', 'Bảo vệ các video riêng tư của bạn bằng mã hóa và mã PIN cực kỳ bảo mật', isDark),
                  _buildBenefitRow(context, 'Không giới hạn số Tab', 'Mở không giới hạn số thẻ trình duyệt web chạy song song', isDark),
                ],
              ),
            ),

            // Packages list
            FutureBuilder<List<Package>>(
              future: _offeringsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                    child: Center(
                      child: Text(
                        'Không thể tải danh sách gói. Vui lòng kiểm tra lại kết nối mạng.',
                        style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[700], fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final packages = snapshot.data!;
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: packages.length,
                  itemBuilder: (context, index) {
                    final package = packages[index];
                    final product = package.storeProduct;
                    
                    // Highlights the best/first option
                    final isHighlighted = index == 0; 
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isHighlighted 
                              ? primaryColor 
                              : (isDark ? const Color(0xFF293244) : const Color(0xFFE5E7EB)),
                          width: isHighlighted ? 2.5 : 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: () => _purchase(package),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            product.title.split('(').first.trim(),
                                            style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.bold, fontSize: 16),
                                          ),
                                          if (isHighlighted) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: primaryColor,
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: const Text(
                                                'KHUYÊN DÙNG',
                                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 8),
                                              ),
                                            ),
                                          ]
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        product.description,
                                        style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  product.priceString,
                                  style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 18),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 8),
            _buildRewardedCard(context),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardedCard(BuildContext context) {
    final subscription = ref.watch(subscriptionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasActiveUnlock = subscription.hasRewardedUnlock && !subscription.isRewardedUnlockExpired;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasActiveUnlock 
              ? const Color(0xFF22C55E) 
              : (isDark ? const Color(0xFF293244) : const Color(0xFFE5E7EB)),
          width: hasActiveUnlock ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasActiveUnlock ? Icons.check_circle : Icons.card_giftcard,
                color: hasActiveUnlock ? const Color(0xFF22C55E) : const Color(0xFFF59E0B),
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  hasActiveUnlock 
                      ? 'Đã kích hoạt quà tặng VIP 24h' 
                      : 'Mở khóa VIP tạm thời (24 giờ)',
                  style: TextStyle(
                    color: isDark ? const Color(0xFFF9FAFB) : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hasActiveUnlock 
                ? 'Bạn đang được sử dụng toàn bộ tính năng PRO miễn phí. Thời gian còn lại: ${subscription.rewardedUnlockHoursRemaining} giờ.'
                : 'Xem một quảng cáo ngắn để nhận ngay 24 giờ sử dụng toàn bộ tính năng PRO: Tải video 4K, Thư mục bảo mật, Tải hàng loạt và tắt quảng cáo.',
            style: TextStyle(
              color: isDark ? Colors.grey[400] : Colors.grey[700],
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          if (hasActiveUnlock)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Ưu đãi đang hoạt động',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF22C55E), fontWeight: FontWeight.bold, fontSize: 13),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.play_circle_filled, color: Colors.white, size: 18),
                label: const Text('Xem quảng cáo để mở khóa', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () async {
                  if (subscription.hasProAccess) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Bạn đang sử dụng gói Pro đầy đủ rồi!')),
                    );
                    return;
                  }

                  final adService = ref.read(adServiceProvider);
                  final rewarded = await adService.showRewardedAd(
                    onRewarded: (reward) async {
                      await ref.read(subscriptionProvider.notifier).grantRewardedUnlock();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Kích hoạt thành công! Bạn được sử dụng tính năng PRO trong 24 giờ.'),
                            backgroundColor: Color(0xFF22C55E),
                          ),
                        );
                      }
                    },
                  );

                  if (!rewarded && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Quảng cáo chưa sẵn sàng hoặc bị hủy giữa chừng.')),
                    );
                  }
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBenefitRow(BuildContext context, String title, String desc, bool isDark) {
    final onSurfaceColor = isDark ? const Color(0xFFF9FAFB) : Colors.black87;
    final primaryColor = isDark ? const Color(0xFFFF3B30) : const Color(0xFF1A73E8);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check, size: 14, color: primaryColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
