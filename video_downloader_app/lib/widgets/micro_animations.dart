import 'package:flutter/material.dart';

/// Continuous gentle pulse — used to draw attention to the download FAB.
class PulseAnimation extends StatefulWidget {

  const PulseAnimation({required this.child, super.key, this.maxScale = 1.06});
  final Widget child;
  final double maxScale;

  @override
  State<PulseAnimation> createState() => _PulseAnimationState();
}

class _PulseAnimationState extends State<PulseAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  late final Animation<double> _scale = Tween<double>(begin: 1, end: widget.maxScale)
      .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: _scale, child: widget.child);
  }
}

/// Scales down slightly while pressed — tactile feedback for taps.
class TapScale extends StatefulWidget {

  const TapScale({required this.child, super.key, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: widget.child,
      ),
    );
  }
}

/// Checkmark that pops in with an elastic bounce — download complete feedback.
class BouncyCheckmark extends StatefulWidget {

  const BouncyCheckmark({
    super.key,
    this.size = 24,
    this.color = const Color(0xFF22C55E),
  });
  final double size;
  final Color color;

  @override
  State<BouncyCheckmark> createState() => _BouncyCheckmarkState();
}

class _BouncyCheckmarkState extends State<BouncyCheckmark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();

  late final Animation<double> _scale =
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Icon(Icons.check_circle, size: widget.size, color: widget.color),
    );
  }
}

/// Skeleton shimmer placeholder shown while lists are loading.
class ShimmerBox extends StatefulWidget {

  const ShimmerBox({
    required this.height, super.key,
    this.width = double.infinity,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });
  final double width;
  final double height;
  final BorderRadius borderRadius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(-1 + 2 * _controller.value, 0),
              end: Alignment(1 + 2 * _controller.value, 0),
              colors: const [
                Color(0xFF1E293B),
                Color(0xFF293244),
                Color(0xFF1E293B),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Grid of shimmer cards matching the Files screen layout.
class ShimmerFileGrid extends StatelessWidget {
  const ShimmerFileGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.95,
      ),
      itemCount: 6,
      itemBuilder: (_, _) => const ShimmerBox(
        height: double.infinity,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    );
  }
}
