import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReviewService {
  static InAppReview _inAppReview = InAppReview.instance;

  static const String _reviewRequestedKey = 'has_requested_review';
  static const String _successfulDownloadsCountKey = 'successful_downloads_count';

  /// Overrides [InAppReview] instance in unit tests.
  static void setInAppReviewForTesting(InAppReview instance) {
    _inAppReview = instance;
  }

  /// Requests a review if conditions are met.
  /// Retries on subsequent completed downloads (>= 2) if review availability
  /// was temporarily false earlier.
  static Future<void> requestReviewIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();

    final hasRequested = prefs.getBool(_reviewRequestedKey) ?? false;
    // If we already requested, don't spam the user.
    if (hasRequested) return;

    final currentCount = (prefs.getInt(_successfulDownloadsCountKey) ?? 0) + 1;
    await prefs.setInt(_successfulDownloadsCountKey, currentCount);

    if (currentCount >= 2 && await _inAppReview.isAvailable()) {
      await _inAppReview.requestReview();
      await prefs.setBool(_reviewRequestedKey, true);
    }
  }

  /// Manually open the store listing (e.g., from a Settings menu).
  static Future<bool> openStoreListing() async {
    try {
      await _inAppReview.openStoreListing();
      return true;
    } catch (_) {
      return false;
    }
  }
}
