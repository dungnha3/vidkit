import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReviewService {
  static final InAppReview _inAppReview = InAppReview.instance;

  static const String _reviewRequestedKey = 'has_requested_review';
  static const String _successfulDownloadsCountKey = 'successful_downloads_count';

  /// Requests a review if conditions are met.
  /// Typically called after a user successfully downloads a video.
  static Future<void> requestReviewIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();

    final hasRequested = prefs.getBool(_reviewRequestedKey) ?? false;
    // If we already requested, don't spam the user.
    if (hasRequested) return;

    int currentCount = (prefs.getInt(_successfulDownloadsCountKey) ?? 0) + 1;
    await prefs.setInt(_successfulDownloadsCountKey, currentCount);

    // Only request review after they've successfully downloaded 2 videos.
    // This ensures they have experienced the core value of the app.
    if (currentCount == 2) {
      if (await _inAppReview.isAvailable()) {
        await _inAppReview.requestReview();
        await prefs.setBool(_reviewRequestedKey, true);
      }
    }
  }

  /// Manually open the store listing (e.g., from a Settings menu)
  static Future<void> openStoreListing() async {
    if (await _inAppReview.isAvailable()) {
      await _inAppReview.openStoreListing(appStoreId: '...', microsoftStoreId: '...');
    }
  }
}
