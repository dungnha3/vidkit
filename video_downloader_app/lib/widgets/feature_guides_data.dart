import 'package:flutter/material.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class GuideStep {
  final int stepNumber;
  final String title;
  final String description;
  final String iconType;
  final Widget mockupWidget;

  const GuideStep({
    required this.stepNumber,
    required this.title,
    required this.description,
    required this.iconType,
    required this.mockupWidget,
  });
}

class FeatureGuideSet {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<GuideStep> steps;

  const FeatureGuideSet({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.steps,
  });
}

class FeatureGuidesData {
  static FeatureGuideSet browseDownloadGuide(AppLocalizations l10n) {
    return FeatureGuideSet(
      id: 'browse_download_v2',
      title: l10n.guideBrowseTitle,
      subtitle: l10n.guideBrowseSubtitle,
      icon: Icons.public,
      steps: [
        GuideStep(
          stepNumber: 1,
          title: l10n.guideBrowseStep1Title,
          description: l10n.guideBrowseStep1Description,
          iconType: 'search',
          mockupWidget: _buildBrowserMockupStep1(),
        ),
        GuideStep(
          stepNumber: 2,
          title: l10n.guideBrowseStep2Title,
          description: l10n.guideBrowseStep2Description,
          iconType: 'detect',
          mockupWidget: _buildBrowserMockupStep3(l10n),
        ),
        GuideStep(
          stepNumber: 3,
          title: l10n.guideBrowseStep3Title,
          description: l10n.guideBrowseStep3Description,
          iconType: 'quality',
          mockupWidget: _buildBrowserMockupStep4(l10n),
        ),
      ],
    );
  }

  static FeatureGuideSet pasteLinkGuide(AppLocalizations l10n) {
    return FeatureGuideSet(
      id: 'paste_link_v2',
      title: l10n.guidePasteTitle,
      subtitle: l10n.guidePasteSubtitle,
      icon: Icons.content_paste_go,
      steps: [
        GuideStep(
          stepNumber: 1,
          title: l10n.guidePasteStep1Title,
          description: l10n.guidePasteStep1Description,
          iconType: 'copy',
          mockupWidget: _buildClipboardMockupStep1(l10n),
        ),
        GuideStep(
          stepNumber: 2,
          title: l10n.guidePasteStep2Title,
          description: l10n.guidePasteStep2Description,
          iconType: 'open',
          mockupWidget: _buildClipboardMockupStep2(l10n),
        ),
      ],
    );
  }

  static List<FeatureGuideSet> allGuides(AppLocalizations l10n) => [
    browseDownloadGuide(l10n),
    vaultGuide(l10n),
    audioGuide(l10n),
    pasteLinkGuide(l10n),
  ];

  // 2. Hướng dẫn Két Bảo Mật Vault (3 trang)
  static FeatureGuideSet vaultGuide(AppLocalizations l10n) {
    return FeatureGuideSet(
      id: 'vault_guide',
      title: l10n.guideVaultTitle,
      subtitle: l10n.guideVaultSubtitle,
      icon: Icons.lock_outline,
      steps: [
        GuideStep(
          stepNumber: 1,
          title: l10n.guideVaultStep1Title,
          description: l10n.guideVaultStep1Description,
          iconType: 'pin',
          mockupWidget: _buildVaultMockupStep1(l10n),
        ),
        GuideStep(
          stepNumber: 2,
          title: l10n.guideVaultStep2Title,
          description: l10n.guideVaultStep2Description,
          iconType: 'move',
          mockupWidget: _buildVaultMockupStep2(l10n),
        ),
        GuideStep(
          stepNumber: 3,
          title: l10n.guideVaultStep3Title,
          description: l10n.guideVaultStep3Description,
          iconType: 'shield',
          mockupWidget: _buildVaultMockupStep3(l10n),
        ),
      ],
    );
  }

  // 3. Hướng dẫn Tách Nhạc MP3 (3 trang)
  static FeatureGuideSet audioGuide(AppLocalizations l10n) {
    return FeatureGuideSet(
      id: 'audio_guide',
      title: l10n.guideAudioTitle,
      subtitle: l10n.guideAudioSubtitle,
      icon: Icons.music_note,
      steps: [
        GuideStep(
          stepNumber: 1,
          title: l10n.guideAudioStep1Title,
          description: l10n.guideAudioStep1Description,
          iconType: 'audio',
          mockupWidget: _buildAudioMockupStep1(l10n),
        ),
        GuideStep(
          stepNumber: 2,
          title: l10n.guideAudioStep2Title,
          description: l10n.guideAudioStep2Description,
          iconType: 'background_play',
          mockupWidget: _buildAudioMockupStep2(l10n),
        ),
        GuideStep(
          stepNumber: 3,
          title: l10n.guideAudioStep3Title,
          description: l10n.guideAudioStep3Description,
          iconType: 'playlist',
          mockupWidget: _buildAudioMockupStep3(l10n),
        ),
      ],
    );
  }

  // --- Mockup Builders ---
  static Widget _buildBrowserMockupStep1() {
    return Builder(
      builder: (context) => _buildMockupFrame(
        header: 'https://example.com/video',
        body: Center(
          child: Icon(
            Icons.search,
            size: 48,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }

  static Widget _buildBrowserMockupStep3([AppLocalizations? l10n]) {
    return Builder(
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return _buildMockupFrame(
          header: l10n?.browserDetectedMediaAction ?? 'Media Detected',
          body: Stack(
            children: [
              ColoredBox(color: VidKitColors.navy.withValues(alpha: 0.78)),
              Positioned(
                bottom: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.35),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.download,
                    color: colors.onPrimary,
                    size: 28,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _buildBrowserMockupStep4([AppLocalizations? l10n]) {
    return _buildMockupFrame(
      header: l10n?.browserDownloadOptionsTitle ?? 'Select Quality',
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildQualityOption('Full HD 1080p', true),
            const SizedBox(height: 6),
            _buildQualityOption('HD 720p', false),
            const SizedBox(height: 6),
            _buildQualityOption(l10n?.filesFilterAudio ?? 'Audio MP3', false),
          ],
        ),
      ),
    );
  }

  static Widget _buildVaultMockupStep1(AppLocalizations l10n) {
    return Builder(
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return _buildMockupFrame(
          header: l10n.vaultSetupPin,
          body: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                4,
                (index) => Container(
                  margin: const EdgeInsets.all(6),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index < 2
                        ? colors.primary
                        : colors.outlineVariant,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static Widget _buildVaultMockupStep2(AppLocalizations l10n) {
    return Builder(
      builder: (context) => _buildMockupFrame(
        header: l10n.vaultMoveTitle,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock,
                size: 40,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.vaultMoveTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildVaultMockupStep3(AppLocalizations l10n) {
    return _buildMockupFrame(
      header: l10n.vaultTitle,
      body: const Center(
        child: Icon(
          Icons.verified_user,
          size: 52,
          color: VidKitColors.success,
        ),
      ),
    );
  }

  static Widget _buildAudioMockupStep1(AppLocalizations l10n) {
    return Builder(
      builder: (context) => _buildMockupFrame(
        header: l10n.filesActionExtractAudio,
        body: Center(
          child: Icon(
            Icons.audiotrack,
            size: 48,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }

  static Widget _buildAudioMockupStep2(AppLocalizations l10n) {
    return Builder(
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return _buildMockupFrame(
          header: l10n.guideAudioBackgroundPlaybackLabel,
          body: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.skip_previous, size: 28, color: colors.onSurface),
                const SizedBox(width: 16),
                Icon(
                  Icons.pause_circle_filled,
                  size: 40,
                  color: colors.primary,
                ),
                const SizedBox(width: 16),
                Icon(Icons.skip_next, size: 28, color: colors.onSurface),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _buildAudioMockupStep3(AppLocalizations l10n) {
    return Builder(
      builder: (context) => _buildMockupFrame(
        header: l10n.filesPlaylists,
        body: Center(
          child: Icon(
            Icons.playlist_play,
            size: 52,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }

  static Widget _buildClipboardMockupStep1([AppLocalizations? l10n]) {
    return Builder(
      builder: (context) => _buildMockupFrame(
        header: l10n?.actionCopyLink ?? 'Copy Video Link',
        body: Center(
          child: Icon(
            Icons.copy,
            size: 44,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }

  static Widget _buildClipboardMockupStep2([AppLocalizations? l10n]) {
    return Builder(
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return _buildMockupFrame(
          header: l10n?.guidePasteStep2Title ?? 'Preview & Download',
          body: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: VidKitColors.navy,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.play_circle_fill,
                        size: 44,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(UiRadius.control),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.download,
                          color: colors.onPrimary,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n?.pasteDownloadAction ?? 'DOWNLOAD',
                          style: TextStyle(
                            color: colors.onPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _buildMockupFrame({
    required String header,
    required Widget body,
  }) {
    return Builder(
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.outline),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(11),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        header,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      Icons.more_vert,
                      size: 14,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
              Expanded(child: body),
            ],
          ),
        );
      },
    );
  }

  static Widget _buildQualityOption(String label, bool isSelected) {
    return Builder(
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? colors.primaryContainer.withValues(alpha: 0.45)
                : colors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? colors.primary : colors.outline,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 14,
                color: isSelected ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: colors.onSurface,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
