import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../providers/subscription_provider.dart';
import '../services/feature_gate.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      _appVersion = '\ (\)';
    });
  }

  @override
  Widget build(BuildContext context) {
    final subscription = ref.watch(subscriptionProvider);
    final chameleonMode = ref.watch(chameleonModeProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF151B2C),
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        children: [
          // Subscription Section
          _buildSectionHeader('Subscription'),
          _buildSettingTile(
            icon: subscription.isPro ? Icons.star : Icons.star_border,
            iconColor: subscription.isPro ? const Color(0xFFF59E0B) : const Color(0xFF6B7280),
            title: subscription.isPro ? 'Pro Member' : 'Free Plan',
            subtitle: subscription.isPro 
                ? 'Enjoying all premium features'
                : 'Upgrade to unlock all features',
            trailing: subscription.isPro ? null : const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: subscription.isPro ? null : () {
              // Navigate to subscription screen
              Navigator.of(context).pushNamed('/subscription');
            },
          ),

          const SizedBox(height: 24),

          // Privacy & Security Section
          _buildSectionHeader('Privacy & Security'),
          _buildSettingTile(
            icon: Icons.lock,
            iconColor: const Color(0xFFFF3B30),
            title: 'Secure Vault',
            subtitle: 'Manage encrypted vault settings',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              if (FeatureGate.canUseVault(subscription)) {
                Navigator.of(context).pushNamed('/vault');
              } else {
                _showProFeatureDialog('Secure Vault');
              }
            },
          ),
          _buildSettingTile(
            icon: Icons.visibility_off,
            iconColor: const Color(0xFF06B6D4),
            title: 'Chameleon Mode',
            subtitle: 'Hide app from recent apps',
            trailing: Switch(
              value: chameleonMode,
              onChanged: (value) {
                ref.read(chameleonModeProvider.notifier).toggle(value);
              },
              activeColor: const Color(0xFF06B6D4),
            ),
            onTap: null,
          ),

          const SizedBox(height: 24),

          // Download Settings Section
          _buildSectionHeader('Downloads'),
          _buildSettingTile(
            icon: Icons.speed,
            iconColor: const Color(0xFF22C55E),
            title: 'Download Speed',
            subtitle: subscription.isPro ? '8 parallel chunks (fastest)' : '2 chunks (Pro: 8 chunks)',
            trailing: subscription.isPro 
                ? const Icon(Icons.check_circle, size: 20, color: Color(0xFF22C55E))
                : const Icon(Icons.lock, size: 20, color: Color(0xFF6B7280)),
            onTap: subscription.isPro ? null : () => _showProFeatureDialog('Fast Downloads'),
          ),
          _buildSettingTile(
            icon: Icons.high_quality,
            iconColor: const Color(0xFFF59E0B),
            title: 'Max Quality',
            subtitle: FeatureGate.maxQuality(subscription),
            trailing: subscription.isPro 
                ? const Icon(Icons.check_circle, size: 20, color: Color(0xFF22C55E))
                : const Icon(Icons.lock, size: 20, color: Color(0xFF6B7280)),
            onTap: subscription.isPro ? null : () => _showProFeatureDialog('4K Quality'),
          ),

          const SizedBox(height: 24),

          // Browser Settings Section
          _buildSectionHeader('Browser'),
          _buildSettingTile(
            icon: Icons.block,
            iconColor: const Color(0xFFEF4444),
            title: 'AdBlocker',
            subtitle: subscription.isPro ? 'Full AdBlock enabled' : 'Basic AdBlock (Pro: Full)',
            trailing: subscription.isPro 
                ? const Icon(Icons.check_circle, size: 20, color: Color(0xFF22C55E))
                : const Icon(Icons.lock, size: 20, color: Color(0xFF6B7280)),
            onTap: subscription.isPro ? null : () => _showProFeatureDialog('AdBlocker'),
          ),
          _buildSettingTile(
            icon: Icons.tab,
            iconColor: const Color(0xFF8B5CF6),
            title: 'Multi-Tab Browsing',
            subtitle: subscription.isPro ? 'Unlimited tabs' : '3 tabs (Pro: Unlimited)',
            trailing: subscription.isPro 
                ? const Icon(Icons.check_circle, size: 20, color: Color(0xFF22C55E))
                : const Icon(Icons.lock, size: 20, color: Color(0xFF6B7280)),
            onTap: subscription.isPro ? null : () => _showProFeatureDialog('Multi-Tab'),
          ),

          const SizedBox(height: 24),

          // About Section
          _buildSectionHeader('About'),
          _buildSettingTile(
            icon: Icons.info,
            iconColor: const Color(0xFF06B6D4),
            title: 'App Version',
            subtitle: _appVersion.isEmpty ? 'Loading...' : _appVersion,
            trailing: null,
            onTap: null,
          ),
          _buildSettingTile(
            icon: Icons.privacy_tip,
            iconColor: const Color(0xFF6B7280),
            title: 'Privacy Policy',
            subtitle: 'Read our privacy policy',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              // TODO: Open privacy policy URL
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: const Color(0xFF1E293B),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: const Text('Privacy Policy', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  content: const Text(
                    'VideoDowload does not collect personal data. All your browsing history, downloads, and vault contents remain on your device only.\n\nFor the full privacy policy, visit our website.',
                    style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 14),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Close', style: TextStyle(color: Color(0xFF06B6D4))),
                    ),
                  ],
                ),
              );
            },
          ),
          _buildSettingTile(
            icon: Icons.code,
            iconColor: const Color(0xFF6B7280),
            title: 'Open Source Licenses',
            subtitle: 'View third-party licenses',
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
            onTap: () {
              showLicensePage(
                context: context,
                applicationName: 'VideoDowload',
                applicationVersion: _appVersion,
              );
            },
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Color(0xFF06B6D4),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget? trailing,
    required VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFFA8B0BA),
          ),
        ),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  void _showProFeatureDialog(String featureName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.star, color: Color(0xFFF59E0B), size: 28),
            const SizedBox(width: 12),
            Text(
              '$featureName',
              style: const TextStyle(color: Colors.white, fontSize: 20),
            ),
          ],
        ),
        content: const Text(
          'This is a Pro feature. Upgrade to unlock unlimited access to all premium features.',
          style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later', style: TextStyle(color: Color(0xFF6B7280))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushNamed('/subscription');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Upgrade', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
