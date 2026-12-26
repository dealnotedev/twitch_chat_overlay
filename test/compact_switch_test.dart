import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twitch_chat_overlay/overlay/compact_switch.dart';

void main() {
  final control = find.byType(CompactSwitch);
  final paint = find.descendant(
    of: control,
    matching: find.byType(CustomPaint),
  );

  Widget example({bool enabled = true}) {
    var value = false;
    return MaterialApp(
      home: Center(
        child: StatefulBuilder(
          builder: (context, setState) => CompactSwitch(
            label: 'New followers',
            value: value,
            onChanged: enabled ? (next) => setState(() => value = next) : null,
          ),
        ),
      ),
    );
  }

  testWidgets('the check stays in the free space left of the thumb', (
    tester,
  ) async {
    await tester.pumpWidget(example());
    expect(tester.getSize(control), const Size(36, 20));
    expect(paint, paintsExactlyCountTimes(#drawPath, 0));
    await tester.tap(control);
    await tester.pump();
    for (var frame = 1; frame <= 6; frame++) {
      await tester.pump(const Duration(milliseconds: 20));
      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(paint)
          .painter!
          .paint(canvas, tester.getSize(control));
      final calls = canvas.invocations.map((entry) => entry.invocation);
      final lastRect = calls.lastWhere((call) => call.memberName == #drawRRect);
      final thumb = lastRect.positionalArguments.first as RRect;
      final checks = calls.where((call) => call.memberName == #drawPath);
      if (frame == 6) {
        expect(thumb.outerRect, const Rect.fromLTWH(19, 3, 14, 14));
        expect(checks, hasLength(1));
      }
      for (final check in checks) {
        final path = check.positionalArguments.first as Path;
        final stroke = check.positionalArguments.last as Paint;
        final bounds = path.getBounds().inflate(stroke.strokeWidth / 2);
        expect(bounds.center.dx, closeTo(10, 1));
        expect(bounds.right, lessThan(thumb.left));
      }
    }
    await tester.tapAt(tester.getTopLeft(control) + const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(paint, paintsExactlyCountTimes(#drawPath, 0));
  });

  testWidgets('only the track responds to clicks and horizontal drags', (
    tester,
  ) async {
    await tester.pumpWidget(example());
    final rect = tester.getRect(control);
    await tester.tapAt(rect.centerLeft - const Offset(2, 0));
    await tester.tapAt(rect.bottomCenter + const Offset(0, 2));
    await tester.pumpAndSettle();
    expect(tester.widget<CompactSwitch>(control).value, isFalse);
    await tester.dragFrom(
      rect.centerLeft + const Offset(5, 0),
      const Offset(25, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<CompactSwitch>(control).value, isTrue);
    await tester.dragFrom(
      rect.centerRight - const Offset(5, 0),
      const Offset(-25, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<CompactSwitch>(control).value, isFalse);
  });

  testWidgets('keyboard and accessibility actions use switch semantics', (
    tester,
  ) async {
    await tester.pumpWidget(example());
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(control),
      isSemantics(
        label: 'New followers',
        isFocused: true,
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(control), isSemantics(isToggled: true));
    await tester.pumpWidget(example(enabled: false));
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(control),
      isSemantics(isEnabled: false, isToggled: false, hasTapAction: false),
    );
  });
}
