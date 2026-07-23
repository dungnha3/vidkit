import 'package:flutter/material.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

class FeedbackDialog extends StatefulWidget {
  const FeedbackDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => const FeedbackDialog(),
    );
  }

  @override
  State<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends State<FeedbackDialog> {
  final _descriptionController = TextEditingController();
  final List<String> _options = [
    'Không tìm thấy nút tải video / Không bắt được link',
    'Không thể duyệt web / Lỗi tải trang',
    'Quá nhiều quảng cáo làm phiền',
    'Tải xuống không thành công / Bị lỗi giữa chừng',
    'Tốc độ tải xuống quá chậm',
    'Lỗi phát video ngoại tuyến',
    'Lỗi ẩn video / Thư mục bảo mật',
    'Khác (Ý kiến đóng góp khác)',
  ];

  final Map<String, bool> _selectedOptions = {};
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    for (final opt in _options) {
      _selectedOptions[opt] = false;
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  bool get _isValid {
    final hasChecked = _selectedOptions.values.any((val) => val);
    final text = _descriptionController.text.trim();
    return hasChecked || text.length >= 6;
  }

  void _submit() {
    if (!_isValid) return;

    setState(() => _isSubmitting = true);

    // Simulate sending feedback to backend
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF10B981),
            content: Text(
              AppLocalizations.of(context)?.feedbackSuccess ?? 'Thank you for your feedback! We will review and improve as soon as possible.',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(12),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF151B2C),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.chat_bubble_outline,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              AppLocalizations.of(context)?.feedbackTitle ?? 'Feedback',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hãy cho chúng tôi biết vấn đề mà bạn đã gặp phải:',
                style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 12),
              ..._options.map((opt) => Theme(
                data: Theme.of(context).copyWith(
                  unselectedWidgetColor: Colors.white30,
                ),
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    opt,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  value: _selectedOptions[opt],
                  activeColor: Theme.of(context).colorScheme.primary,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (val) {
                    setState(() {
                      _selectedOptions[opt] = val ?? false;
                    });
                  },
                ),
              )),
              const SizedBox(height: 16),
              const Text(
                'Mô tả chi tiết (Tùy chọn, tối thiểu 6 ký tự):',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descriptionController,
                maxLines: 3,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                onChanged: (val) {
                  setState(() {}); // Rebuild to update submit button status
                },
                decoration: InputDecoration(
                  hintText: 'Nhập ý kiến hoặc mô tả vấn đề của bạn ở đây...',
                  hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
                  filled: true,
                  fillColor: const Color(0xFF0B0F19),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text(
            'Hủy',
            style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w600),
          ),
        ),
        ElevatedButton(
          onPressed: (_isValid && !_isSubmitting) ? _submit : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            disabledBackgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  'Gửi',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }
}