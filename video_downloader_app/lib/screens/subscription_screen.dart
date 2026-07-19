import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../providers/app_providers.dart';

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
        const SnackBar(content: Text('Success! You are now a Pro user.')),
      );
      Navigator.of(context).pop();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Purchase failed or was cancelled.')),
      );
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark ? const Color(0xFFF9FAFB) : Colors.black87;
    final primaryColor = isDark ? const Color(0xFFFF3B30) : const Color(0xFF1A73E8);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Go Pro Premium', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'SPECIAL OFFER',
                      style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.5),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Unlock Pro Superpowers',
                    style: TextStyle(color: onSurfaceColor, fontSize: 22, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Level up your downloading and browsing experience',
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
                    'What you get:',
                    style: TextStyle(color: onSurfaceColor, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildBenefitRow(context, 'No Ads', 'Enjoy 100% ad-free downloading and browsing experience', isDark),
                  _buildBenefitRow(context, 'Unlimited 4K Quality', 'Download streaming videos in full original quality, up to 4K resolution', isDark),
                  _buildBenefitRow(context, 'Secure Lock Folder', 'Protect your personal media gallery with PIN & biometric authentication', isDark),
                  _buildBenefitRow(context, 'Multi-Tab browsing', 'Open unlimited web tabs, switch tabs instantly, and keep sessions alive', isDark),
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
                        'Could not load offerings. Make sure your Play Store configuration is set up.',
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
                                                'POPULAR',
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
          ],
        ),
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
              color: primaryColor.withOpacity(0.15),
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
