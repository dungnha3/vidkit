import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/widgets/flat_ui.dart';

void main() {
  testWidgets('setting row remains usable with enlarged text and trailing UI', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SizedBox(
              width: 320,
              child: FlatSetting(
                icon: Icons.public,
                label: 'Set as the default browser for supported links',
                right: const Icon(Icons.arrow_forward_ios),
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(FlatSetting)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('setting row supports keyboard activation', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlatSetting(
            icon: Icons.language,
            label: 'Language',
            onTap: () => taps++,
          ),
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('flat toggle exposes a 48dp target and checked state', (
    tester,
  ) async {
    var value = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => FlatToggle(
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byType(FlatToggle));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    final semantics = tester.getSemantics(find.byType(Switch));
    expect(semantics.flagsCollection.isToggled, ui.Tristate.isTrue);

    await tester.tap(find.byType(FlatToggle));
    await tester.pump();
    expect(value, isFalse);
  });

  testWidgets('flat toggle supports keyboard activation', (tester) async {
    var value = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => FlatToggle(
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(value, isTrue);
  });
}
