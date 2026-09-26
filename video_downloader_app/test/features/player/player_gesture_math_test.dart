import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/player/player_gesture_math.dart';

void main() {
  group('verticalGestureValue', () {
    test('uses total displacement from gesture start', () {
      expect(
        verticalGestureValue(
          initialValue: 0.4,
          startY: 500,
          currentY: 300,
          height: 1000,
        ),
        closeTo(0.6, 0.000001),
      );
    });

    test('clamps values to the supported range', () {
      expect(
        verticalGestureValue(
          initialValue: 0.9,
          startY: 500,
          currentY: -500,
          height: 1000,
        ),
        1.0,
      );
    });
  });

  test('seek target and displayed offset share the same displacement', () {
    final result = horizontalSeekResult(
      initialPosition: const Duration(seconds: 40),
      duration: const Duration(seconds: 100),
      startX: 100,
      currentX: 300,
      width: 1000,
    );

    expect(result.target, const Duration(seconds: 60));
    expect(result.offset, const Duration(seconds: 20));
  });
}
