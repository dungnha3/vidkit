part of 'settings_screen.dart';

extension _SettingsSections on _SettingsScreenState {
  Widget _buildSubscriptionCard(dynamic subscription, BuildContext context) {
    final isPro = subscription.isPro;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPro
              ? [const Color(0xFFF59E0B), const Color(0xFFD97706)]
              : [
                  const Color(0xFF8B5CF6),
                  Theme.of(context).colorScheme.primary,
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:
                (isPro
                        ? const Color(0xFFF59E0B)
                        : Theme.of(context).colorScheme.primary)
                    .withValues(alpha: 0.2),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isPro
                ? null
                : () => Navigator.of(context).pushNamed('/subscription'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isPro ? Icons.workspace_premium : Icons.star,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPro ? 'Thành viên PRO' : 'Nâng cấp bản PRO',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isPro
                              ? 'Bạn đang sở hữu mọi tính năng cao cấp'
                              : 'Mở khóa tải 4K, tốc độ x8 và chặn quảng cáo',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isPro)
                    const Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white,
                      size: 16,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return FlatLabel(text: title);
  }

  Widget _buildSettingTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget? trailing,
    required VoidCallback? onTap,
  }) {
    // Simplify for Figma UI
    var rightWidget = trailing;
    if (trailing == null && onTap != null) {
      rightWidget = const Icon(
        Icons.arrow_forward_ios,
        size: 14,
        color: Colors.white24,
      );
    }

    // Ignore iconColor and subtitle per Figma
    return FlatSetting(
      icon: icon,
      label: title,
      right: rightWidget,
      onTap: onTap,
    );
  }

  Future<void> _confirmClearCache() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Dọn dẹp cache',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Bạn có chắc chắn muốn dọn dẹp cache trình duyệt? Việc này sẽ xóa toàn bộ cookie, tệp tạm thời và giúp giải phóng dung lượng bộ nhớ thiết bị.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _clearCache();
            },
            child: const Text(
              'Đồng ý dọn',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeSelector() {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.04)
              : Colors.black.withValues(alpha: 0.04),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Giao diện',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tự động theo chế độ của thiết bị',
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? const Color(0xFF717182) : Colors.black45,
                    ),
                  ),
                ],
              ),
              Text(
                themeMode == ThemeMode.system
                    ? 'Theo máy'
                    : themeMode == ThemeMode.light
                    ? 'Sáng'
                    : 'Tối',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildThemeOptionButton(
                  value: ThemeMode.system,
                  label: 'Theo máy',
                  icon: Icons.brightness_auto_outlined,
                  isSelected: themeMode == ThemeMode.system,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeOptionButton(
                  value: ThemeMode.light,
                  label: 'Sáng',
                  icon: Icons.light_mode_outlined,
                  isSelected: themeMode == ThemeMode.light,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeOptionButton(
                  value: ThemeMode.dark,
                  label: 'Tối',
                  icon: Icons.dark_mode_outlined,
                  isSelected: themeMode == ThemeMode.dark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOptionButton({
    required ThemeMode value,
    required String label,
    required IconData icon,
    required bool isSelected,
  }) {
    final primaryColor = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        ref.read(themeModeProvider.notifier).setMode(value);
      },
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark
                    ? const Color(0xFF1B2230)
                    : primaryColor.withValues(alpha: 0.08))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? primaryColor
                : (isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.08)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected
                  ? primaryColor
                  : (isDark ? const Color(0xFF717182) : Colors.black54),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? primaryColor
                    : (isDark ? const Color(0xFF717182) : Colors.black54),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
