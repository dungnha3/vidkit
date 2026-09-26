class HorizontalSeekResult {
  const HorizontalSeekResult({required this.target, required this.offset});

  final Duration target;
  final Duration offset;
}

double verticalGestureValue({
  required double initialValue,
  required double startY,
  required double currentY,
  required double height,
}) {
  if (height <= 0) return initialValue.clamp(0.0, 1.0);
  return (initialValue + ((startY - currentY) / height)).clamp(0.0, 1.0);
}

HorizontalSeekResult horizontalSeekResult({
  required Duration initialPosition,
  required Duration duration,
  required double startX,
  required double currentX,
  required double width,
}) {
  final durationMs = duration.inMilliseconds;
  if (durationMs <= 0 || width <= 0) {
    return HorizontalSeekResult(target: initialPosition, offset: Duration.zero);
  }

  final displacement = (currentX - startX) / width;
  final targetMs = (initialPosition.inMilliseconds + displacement * durationMs)
      .clamp(0.0, durationMs.toDouble())
      .round();
  final target = Duration(milliseconds: targetMs);
  return HorizontalSeekResult(target: target, offset: target - initialPosition);
}
