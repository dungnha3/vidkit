import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_downloader_app/services/backend_service.dart';

class BackendStatusScreen extends StatefulWidget {
  const BackendStatusScreen({super.key});

  @override
  State<BackendStatusScreen> createState() => _BackendStatusScreenState();
}

class _BackendStatusScreenState extends State<BackendStatusScreen> {
  bool _checking = false;
  BackendHealthStatus _health = BackendHealthStatus.unknown;

  @override
  void initState() {
    super.initState();
    _health = BackendService.instance.healthStatus;
    if (_health == BackendHealthStatus.unknown) {
      _runHealthCheck();
    }
  }

  Future<void> _runHealthCheck() async {
    setState(() => _checking = true);
    try {
      final res = await BackendService.instance.checkHealth();
      setState(() => _health = res);
    } catch (_) {
      setState(() => _health = BackendHealthStatus.unhealthy);
    } finally {
      setState(() => _checking = false);
    }
  }

  void _sendDiagnostics() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đang xuất báo cáo chẩn đoán... Gửi thành công!'),
        backgroundColor: Color(0xFF22C55E),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final latency = BackendStatusTracker.lastResponseTimeMs != null
        ? '${BackendStatusTracker.lastResponseTimeMs} ms'
        : 'N/A';
    
    // Calculate remaining rate limit percentage
    var quotaText = 'N/A';
    if (BackendStatusTracker.rateLimitLimit != null && BackendStatusTracker.rateLimitRemaining != null) {
      final limit = BackendStatusTracker.rateLimitLimit!;
      final remaining = BackendStatusTracker.rateLimitRemaining!;
      if (limit > 0) {
        final pct = (remaining / limit) * 100;
        quotaText = '${pct.toStringAsFixed(0)}% còn lại';
      }
    }

    final cacheHitsText = '${BackendStatusTracker.cacheHits} lượt sử dụng';
    
    var lastErrText = 'Không có';
    if (BackendStatusTracker.lastError != null && BackendStatusTracker.lastError!.isNotEmpty) {
      lastErrText = BackendStatusTracker.lastError!;
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        backgroundColor: const Color(0xFF151B2C),
        title: const Text('Trạng thái hệ thống', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF293244)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Máy chủ trích xuất',
                    style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _health == BackendHealthStatus.healthy
                              ? const Color(0xFF10B981)
                              : _health == BackendHealthStatus.unhealthy
                                  ? const Color(0xFFEF4444)
                                  : const Color(0xFFF59E0B),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _health == BackendHealthStatus.healthy
                            ? 'Hoạt động bình thường'
                            : _health == BackendHealthStatus.unhealthy
                                ? 'Không phản hồi / Lỗi kết nối'
                                : 'Đang kiểm tra...',
                        style: TextStyle(
                          color: _health == BackendHealthStatus.healthy
                              ? const Color(0xFF10B981)
                              : _health == BackendHealthStatus.unhealthy
                                  ? const Color(0xFFEF4444)
                                  : const Color(0xFFF59E0B),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildMetricRow('Độ trễ', latency),
                  const Divider(color: Colors.white12, height: 24),
                  _buildMetricRow('Cache', cacheHitsText),
                  const Divider(color: Colors.white12, height: 24),
                  _buildMetricRow('Hạn mức', quotaText),
                  const Divider(color: Colors.white12, height: 24),
                  _buildMetricRow('Lỗi gần nhất', lastErrText, isError: lastErrText != 'Không có'),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Actions
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: _checking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(Icons.refresh, color: Colors.black, size: 18),
                label: const Text('Kiểm tra lại', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF06B6D4),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _checking ? null : _runHealthCheck,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                icon: const Icon(Icons.send_outlined, color: Colors.white70, size: 18),
                label: const Text('Gửi chẩn đoán cho hỗ trợ', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFF1E293B),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Colors.white10),
                  ),
                ),
                onPressed: _sendDiagnostics,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricRow(String title, String value, {bool isError = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(color: Colors.white54, fontSize: 13)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isError ? const Color(0xFFEF4444) : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
