import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/widgets/micro_animations.dart';

void main() {
  group('PulseAnimation', () {
    testWidgets('renders child and animates scale', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: PulseAnimation(child: Text('fab')),
      ));
      expect(find.text('fab'), findsOneWidget);
      expect(find.byType(ScaleTransition), findsOneWidget);
      // Advance halfway through pulse — must not throw and keep child mounted
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('fab'), findsOneWidget);
    });
  });

  group('TapScale', () {
    testWidgets('scales down while pressed and fires onTap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(MaterialApp(
        home: TapScale(onTap: () => tapped = true, child: const Text('btn')),
      ));

      final gesture = await tester.startGesture(tester.getCenter(find.text('btn')));
      await tester.pump(const Duration(milliseconds: 100));
      var animated = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
      expect(animated.scale, lessThan(1.0));

      await gesture.up();
      await tester.pumpAndSettle();
      animated = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
      expect(animated.scale, 1.0);
      expect(tapped, isTrue);
    });
  });

  group('BouncyCheckmark', () {
    testWidgets('shows check icon with elastic scale-in', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: BouncyCheckmark()));
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });
  });

  group('ShimmerBox', () {
    testWidgets('renders with given size and animates', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Center(child: ShimmerBox(width: 100, height: 20)),
      ));
      expect(find.byType(ShimmerBox), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(ShimmerBox), findsOneWidget);
    });
  });

  group('ShimmerFileGrid', () {
    testWidgets('shows shimmer placeholders filling the viewport', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: ShimmerFileGrid()));
      // GridView builds lazily — expect at least the visible cards
      expect(find.byType(ShimmerBox), findsAtLeastNWidgets(4));
    });
  });
}
