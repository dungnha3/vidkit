import 'package:flutter/material.dart';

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
  static List<FeatureGuideSet> get allGuides => [
        browserGuide,
        vaultGuide,
        audioGuide,
        clipboardGuide,
      ];

  // 1. Hướng dẫn Duyệt Web & Tải Video (4 trang)
  static final FeatureGuideSet browserGuide = FeatureGuideSet(
    id: 'browser_guide',
    title: 'Cách Duyệt Web & Tải Video',
    subtitle: 'Tìm kiếm, tự động bắt link và tải video HD',
    icon: Icons.public,
    steps: [
      GuideStep(
        stepNumber: 1,
        title: 'Mở Trình Duyệt Web',
        description:
            'Nhập địa chỉ trang web hoặc từ khóa tìm kiếm vào thanh địa chỉ bên dưới.',
        iconType: 'search',
        mockupWidget: _buildBrowserMockupStep1(),
      ),
      GuideStep(
        stepNumber: 2,
        title: 'Mở Video Cần Tải',
        description:
            'Bấm phát video trên trang web để hệ thống tự động quét và phân tích đường dẫn video.',
        iconType: 'play',
        mockupWidget: _buildBrowserMockupStep2(),
      ),
      GuideStep(
        stepNumber: 3,
        title: 'Bấm Nút Tải Xuống',
        description:
            'Khi phát hiện video, nút Tải xuống màu xanh lá sẽ phát sáng. Bấm vào nút để bắt đầu.',
        iconType: 'download',
        mockupWidget: _buildBrowserMockupStep3(),
      ),
      GuideStep(
        stepNumber: 4,
        title: 'Chọn Chất Lượng & Lưu',
        description:
            'Chọn độ phân giải mong muốn (1080p, 720p, 480p hoặc MP3) và nhấn Tải về.',
        iconType: 'quality',
        mockupWidget: _buildBrowserMockupStep4(),
      ),
    ],
  );

  // 2. Hướng dẫn Két Bảo Mật Vault (3 trang)
  static final FeatureGuideSet vaultGuide = FeatureGuideSet(
    id: 'vault_guide',
    title: 'Cách Sử Dụng Két Bảo Mật Vault',
    subtitle: 'Đặt mã PIN và ẩn video riêng tư',
    icon: Icons.lock_outline,
    steps: [
      GuideStep(
        stepNumber: 1,
        title: 'Thiết Lập Mã PIN Bảo Mật',
        description:
            'Vào tab Két Bảo Mật và nhập mã PIN 4 chữ số cá nhân để khóa các tệp riêng tư.',
        iconType: 'pin',
        mockupWidget: _buildVaultMockupStep1(),
      ),
      GuideStep(
        stepNumber: 2,
        title: 'Chuyển Video Vào Két',
        description:
            'Tại danh sách tệp đã tải, chọn video và bấm "Chuyển vào Két Vault" để mã hóa tệp.',
        iconType: 'move',
        mockupWidget: _buildVaultMockupStep2(),
      ),
      GuideStep(
        stepNumber: 3,
        title: 'Ẩn Hoàn Toàn Khỏi Thư Viện Máy',
        description:
            'Các tệp trong Vault sẽ bị ẩn hoàn toàn khỏi bộ sưu tập và các app quản lý tệp bên ngoài.',
        iconType: 'shield',
        mockupWidget: _buildVaultMockupStep3(),
      ),
    ],
  );

  // 3. Hướng dẫn Tách Nhạc MP3 (3 trang)
  static final FeatureGuideSet audioGuide = FeatureGuideSet(
    id: 'audio_guide',
    title: 'Tách Nhạc MP3 & Quản Lý Playlist',
    subtitle: 'Chuyển đổi video sang audio nghe nhạc nền',
    icon: Icons.music_note,
    steps: [
      GuideStep(
        stepNumber: 1,
        title: 'Tách Nhạc Từ Video',
        description:
            'Trong tệp video đã tải, chọn "Trích xuất Audio" để chuyển đổi sang tệp nhạc MP3/M4A.',
        iconType: 'audio',
        mockupWidget: _buildAudioMockupStep1(),
      ),
      GuideStep(
        stepNumber: 2,
        title: 'Phát Nhạc Chạy Nền',
        description:
            'Nghe nhạc mượt mà ngay cả khi tắt màn hình điện thoại hoặc chuyển sang app khác.',
        iconType: 'background_play',
        mockupWidget: _buildAudioMockupStep2(),
      ),
      GuideStep(
        stepNumber: 3,
        title: 'Tạo Danh Sách Yêu Thích',
        description:
            'Gom nhóm các bài hát phát hành yêu thích vào Playlist cá nhân tiện lợi.',
        iconType: 'playlist',
        mockupWidget: _buildAudioMockupStep3(),
      ),
    ],
  );

  // 4. Hướng dẫn Dán Link Clipboard Nhanh (3 trang)
  static final FeatureGuideSet clipboardGuide = FeatureGuideSet(
    id: 'clipboard_guide',
    title: 'Cách Bắt Link Nhanh Qua Clipboard',
    subtitle: 'Copy đường dẫn và dán tải tức thì',
    icon: Icons.content_paste_go,
    steps: [
      GuideStep(
        stepNumber: 1,
        title: 'Sao Chép Link Video',
        description:
            'Sao chép (Copy) đường dẫn trang web video từ bất kỳ ứng dụng nào (Facebook, Tiktok,...).',
        iconType: 'copy',
        mockupWidget: _buildClipboardMockupStep1(),
      ),
      GuideStep(
        stepNumber: 2,
        title: 'Mở Ứng Dụng Tải Video',
        description:
            'Mở ứng dụng, hệ thống sẽ tự động phát hiện đường dẫn trong bộ nhớ tạm.',
        iconType: 'detect',
        mockupWidget: _buildClipboardMockupStep2(),
      ),
      GuideStep(
        stepNumber: 3,
        title: 'Xác Nhận & Tải Tức Thì',
        description:
            'Chỉ cần bấm "Tải ngay" trên hộp thoại xuất hiện để bắt đầu tải xuống ngay lập tức.',
        iconType: 'instant',
        mockupWidget: _buildClipboardMockupStep3(),
      ),
    ],
  );

  // --- Mockup Builders ---
  static Widget _buildBrowserMockupStep1() {
    return _buildMockupFrame(
      header: 'https://example.com/video',
      body: Center(
        child: Icon(Icons.search, size: 48, color: const Color(0xFF00B074)),
      ),
    );
  }

  static Widget _buildBrowserMockupStep2() {
    return _buildMockupFrame(
      header: 'Video Sites - Playing...',
      body: Container(
        color: Colors.black87,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.play_circle_fill, size: 56, color: Colors.white),
            Positioned(
              bottom: 8,
              left: 12,
              right: 12,
              child: LinearProgressIndicator(
                value: 0.35,
                color: const Color(0xFF00B074),
                backgroundColor: Colors.white24,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildBrowserMockupStep3() {
    return _buildMockupFrame(
      header: 'Video Detected!',
      body: Stack(
        children: [
          Container(color: Colors.black54),
          Positioned(
            bottom: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: Color(0xFF00B074),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x6600B074),
                    blurRadius: 12,
                    spreadRadius: 4,
                  )
                ],
              ),
              child: const Icon(Icons.download, color: Colors.white, size: 28),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildBrowserMockupStep4() {
    return _buildMockupFrame(
      header: 'Select Quality',
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildQualityOption('Full HD 1080p', true),
            const SizedBox(height: 6),
            _buildQualityOption('HD 720p', false),
            const SizedBox(height: 6),
            _buildQualityOption('Audio MP3', false),
          ],
        ),
      ),
    );
  }

  static Widget _buildVaultMockupStep1() {
    return _buildMockupFrame(
      header: 'Set Vault PIN',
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
                color: index < 2 ? const Color(0xFF00B074) : Colors.grey[300],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _buildVaultMockupStep2() {
    return _buildMockupFrame(
      header: 'Move to Vault',
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.lock, size: 40, color: Color(0xFF00B074)),
            SizedBox(height: 8),
            Text('Mã hóa & Ẩn tệp',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  static Widget _buildVaultMockupStep3() {
    return _buildMockupFrame(
      header: 'Protected Vault',
      body: Center(
        child: Icon(Icons.verified_user,
            size: 52, color: const Color(0xFF00B074)),
      ),
    );
  }

  static Widget _buildAudioMockupStep1() {
    return _buildMockupFrame(
      header: 'Extract Audio',
      body: Center(
        child: Icon(Icons.audiotrack, size: 48, color: const Color(0xFF00B074)),
      ),
    );
  }

  static Widget _buildAudioMockupStep2() {
    return _buildMockupFrame(
      header: 'Background Playing',
      body: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.skip_previous, size: 28),
            SizedBox(width: 16),
            Icon(Icons.pause_circle_filled,
                size: 40, color: Color(0xFF00B074)),
            SizedBox(width: 16),
            Icon(Icons.skip_next, size: 28),
          ],
        ),
      ),
    );
  }

  static Widget _buildAudioMockupStep3() {
    return _buildMockupFrame(
      header: 'My Playlist',
      body: Center(
        child: Icon(Icons.playlist_play,
            size: 52, color: const Color(0xFF00B074)),
      ),
    );
  }

  static Widget _buildClipboardMockupStep1() {
    return _buildMockupFrame(
      header: 'Copy Video Link',
      body: Center(
        child: Icon(Icons.copy, size: 44, color: const Color(0xFF00B074)),
      ),
    );
  }

  static Widget _buildClipboardMockupStep2() {
    return _buildMockupFrame(
      header: 'Auto Detection',
      body: Center(
        child: Icon(Icons.find_in_page,
            size: 44, color: const Color(0xFF00B074)),
      ),
    );
  }

  static Widget _buildClipboardMockupStep3() {
    return _buildMockupFrame(
      header: 'Instant Download',
      body: Center(
        child: ElevatedButton.icon(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00B074),
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.download, color: Colors.white, size: 18),
          label: const Text('TẢI NGAY',
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  static Widget _buildMockupFrame(
      {required String header, required Widget body}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(11)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    header,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.more_vert, size: 14, color: Colors.grey),
              ],
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }

  static Widget _buildQualityOption(String label, bool isSelected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0x1900B074) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSelected ? const Color(0xFF00B074) : Colors.grey[300]!,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isSelected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            size: 14,
            color: isSelected ? const Color(0xFF00B074) : Colors.grey,
          ),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      isSelected ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}
