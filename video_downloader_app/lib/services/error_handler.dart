import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../providers/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// IMPROVED Error Handling with User-Friendly Messages
/// 
/// CHANGES:
/// - Specific error messages instead of generic
/// - Recovery suggestions
/// - Error categorization
/// - Retry mechanisms
/// - User feedback collection
class AppErrorHandler {
  static AppErrorHandler? _instance;
  static AppErrorHandler get instance {
    _instance ??= AppErrorHandler._();
    return _instance!;
  }

  AppErrorHandler._();

  // ==========================================
  // ERROR CATEGORIES
  // ==========================================

  static const Map<ErrorCategory, ErrorConfig> errorConfigs = {
    ErrorCategory.network: ErrorConfig(
      icon: Icons.wifi_off,
      color: Color(0xFFEF4444),
      title: 'Connection Problem',
      showRetry: true,
    ),
    ErrorCategory.server: ErrorConfig(
      icon: Icons.cloud_off,
      color: Color(0xFFF59E0B),
      title: 'Server Unavailable',
      showRetry: true,
    ),
    ErrorCategory.notFound: ErrorConfig(
      icon: Icons.search_off,
      color: Color(0xFF6B7280),
      title: 'Not Found',
      showRetry: false,
    ),
    ErrorCategory.permission: ErrorConfig(
      icon: Icons.lock,
      color: Color(0xFFEF4444),
      title: 'Permission Denied',
      showRetry: false,
    ),
    ErrorCategory.unsupported: ErrorConfig(
      icon: Icons.info,
      color: Color(0xFF06B6D4),
      title: 'Not Supported',
      showRetry: false,
    ),
    ErrorCategory.authentication: ErrorConfig(
      icon: Icons.key,
      color: Color(0xFFF59E0B),
      title: 'Authentication Required',
      showRetry: true,
    ),
    ErrorCategory.storage: ErrorConfig(
      icon: Icons.storage,
      color: Color(0xFFEF4444),
      title: 'Storage Error',
      showRetry: true,
    ),
    ErrorCategory.download: ErrorConfig(
      icon: Icons.download_for_offline,
      color: Color(0xFFEF4444),
      title: 'Download Failed',
      showRetry: true,
    ),
    ErrorCategory.unknown: ErrorConfig(
      icon: Icons.error,
      color: Color(0xFFEF4444),
      title: 'Something Went Wrong',
      showRetry: true,
    ),
  };

  // ==========================================
  // PUBLIC METHODS
  // ==========================================

  /// Show user-friendly error dialog
  Future<void> showError(
    BuildContext context, {
    required dynamic error,
    ErrorCategory category = ErrorCategory.unknown,
    VoidCallback? onRetry,
    VoidCallback? onReport,
  }) async {
    final config = errorConfigs[category]!;
    final message = _getUserFriendlyMessage(error, category);
    final suggestion = _getSuggestion(error, category);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: config.color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(config.icon, color: config.color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                config.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            if (suggestion.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: config.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: config.color.withOpacity(0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lightbulb_outline, color: config.color, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        suggestion,
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (onReport != null)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                onReport();
              },
              child: const Text('Report', style: TextStyle(color: Color(0xFF6B7280))),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close', style: TextStyle(color: Color(0xFF6B7280))),
          ),
          if (config.showRetry && onRetry != null)
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                onRetry();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: config.color,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Try Again', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  /// Show simple snackbar error
  void showSnackBar(
    BuildContext context,
    String message, {
    ErrorCategory category = ErrorCategory.unknown,
    VoidCallback? onAction,
    String? actionLabel,
  }) {
    final config = errorConfigs[category]!;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1E293B),
        content: Row(
          children: [
            Icon(config.icon, color: config.color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
        action: onAction != null
            ? SnackBarAction(
                label: actionLabel ?? 'Action',
                textColor: const Color(0xFF06B6D4),
                onPressed: onAction,
              )
            : null,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  /// Categorize error
  ErrorCategory categorizeError(dynamic error) {
    if (error is NetworkException) return ErrorCategory.network;
    if (error is ServerException) return ErrorCategory.server;
    if (error is NotFoundException) return ErrorCategory.notFound;
    if (error is PermissionException) return ErrorCategory.permission;
    if (error is UnsupportedException) return ErrorCategory.unsupported;
    if (error is AuthenticationException) return ErrorCategory.authentication;
    if (error is StorageException) return ErrorCategory.storage;
    if (error is DownloadException) return ErrorCategory.download;
    return ErrorCategory.unknown;
  }

  // ==========================================
  // PRIVATE METHODS
  // ==========================================

  String _getUserFriendlyMessage(dynamic error, ErrorCategory category) {
    // Map specific errors to friendly messages
    if (error.toString().contains('timeout')) {
      return 'The operation took too long. Please check your connection and try again.';
    }
    if (error.toString().contains('SocketException')) {
      return 'No internet connection. Please connect to Wi-Fi or mobile data.';
    }
    if (error.toString().contains('FormatException')) {
      return 'Invalid response from server. Please try again later.';
    }
    if (error.toString().contains('HandshakeException')) {
      return 'Secure connection failed. Please check your network.';
    }

    switch (category) {
      case ErrorCategory.network:
        return 'Unable to connect. Please check your internet connection.';
      case ErrorCategory.server:
        return 'Our servers are temporarily down. We\'re working on it!';
      case ErrorCategory.notFound:
        return 'The requested resource was not found.';
      case ErrorCategory.permission:
        return 'You don\'t have permission to perform this action.';
      case ErrorCategory.unsupported:
        return 'This feature is not supported on your device.';
      case ErrorCategory.authentication:
        return 'Please authenticate to continue.';
      case ErrorCategory.storage:
        return 'Unable to access storage. Please check available space.';
      case ErrorCategory.download:
        return 'Download failed. Please try again.';
      case ErrorCategory.unknown:
        return 'An unexpected error occurred. Our team has been notified.';
    }
  }

  String _getSuggestion(dynamic error, ErrorCategory category) {
    switch (category) {
      case ErrorCategory.network:
        return 'Tip: Check Wi-Fi, mobile data, and airplane mode.';
      case ErrorCategory.server:
        return 'Tip: This is temporary. Try again in a few minutes.';
      case ErrorCategory.storage:
        return 'Tip: Free up space or change download location in Settings.';
      case ErrorCategory.download:
        return 'Tip: Check storage space and internet connection.';
      case ErrorCategory.permission:
        return 'Tip: Go to Settings > Apps > VideoDowload > Permissions.';
      default:
        return '';
    }
  }
}

// ==========================================
// CUSTOM EXCEPTIONS
// ==========================================

class NetworkException implements Exception {
  final String message;
  NetworkException([this.message = 'Network error']);
  @override
  String toString() => message;
}

class ServerException implements Exception {
  final String message;
  final int? statusCode;
  ServerException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

class NotFoundException implements Exception {
  final String message;
  NotFoundException([this.message = 'Not found']);
  @override
  String toString() => message;
}

class PermissionException implements Exception {
  final String message;
  PermissionException([this.message = 'Permission denied']);
  @override
  String toString() => message;
}

class UnsupportedException implements Exception {
  final String message;
  UnsupportedException([this.message = 'Not supported']);
  @override
  String toString() => message;
}

class AuthenticationException implements Exception {
  final String message;
  AuthenticationException([this.message = 'Authentication required']);
  @override
  String toString() => message;
}

class StorageException implements Exception {
  final String message;
  StorageException([this.message = 'Storage error']);
  @override
  String toString() => message;
}

class DownloadException implements Exception {
  final String message;
  DownloadException([this.message = 'Download failed']);
  @override
  String toString() => message;
}

// ==========================================
// SUPPORTING CLASSES
// ==========================================

enum ErrorCategory {
  network,
  server,
  notFound,
  permission,
  unsupported,
  authentication,
  storage,
  download,
  unknown,
}

class ErrorConfig {
  final IconData icon;
  final Color color;
  final String title;
  final bool showRetry;

  const ErrorConfig({
    required this.icon,
    required this.color,
    required this.title,
    required this.showRetry,
  });
}

// ==========================================
// WIDGET FOR LOADING STATES
// ==========================================

/// Improved loading state widget with skeleton screen
class LoadingStateWidget extends StatelessWidget {
  final String? message;
  final double? progress;
  final bool showSkeleton;
  final int skeletonLines;

  const LoadingStateWidget({
    super.key,
    this.message,
    this.progress,
    this.showSkeleton = false,
    this.skeletonLines = 3,
  });

  @override
  Widget build(BuildContext context) {
    if (showSkeleton) {
      return _buildSkeleton();
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (progress != null) ...[
            SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(
                value: progress,
                backgroundColor: const Color(0xFF1E293B),
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF06B6D4)),
                strokeWidth: 6,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${(progress! * 100).toInt()}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ] else ...[
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF06B6D4)),
              strokeWidth: 3,
            ),
          ],
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: skeletonLines,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF151B2C),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                SizedBox(width: 16),
                _SkeletonBox(width: 50, height: 50, isCircle: true),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _SkeletonBox(width: double.infinity, height: 12),
                      SizedBox(height: 8),
                      _SkeletonBox(width: 150, height: 12),
                    ],
                  ),
                ),
                SizedBox(width: 16),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SkeletonBox extends StatefulWidget {
  final double width;
  final double height;
  final bool isCircle;

  const _SkeletonBox({
    required this.width,
    required this.height,
    this.isCircle = false,
  });

  @override
  State<_SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<_SkeletonBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: widget.isCircle ? null : BorderRadius.circular(4),
            gradient: LinearGradient(
              colors: [
                const Color(0xFF151B2C),
                const Color(0xFF1E293B),
                const Color(0xFF151B2C),
              ],
              stops: [
                _controller.value - 0.3,
                _controller.value,
                _controller.value + 0.3,
              ].map((s) => s.clamp(0.0, 1.0)).toList(),
            ),
          ),
        );
      },
    );
  }
}

// ==========================================
// EMPTY STATE WIDGET
// ==========================================

class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: (iconColor ?? const Color(0xFF06B6D4)).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 64,
                color: iconColor ?? const Color(0xFF06B6D4),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            if (description != null) ...[
              const SizedBox(height: 12),
              Text(
                description!,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onAction!();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: iconColor ?? const Color(0xFF06B6D4),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  actionLabel!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
