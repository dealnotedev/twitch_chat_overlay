import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twitch_chat_overlay/platform/overlay_host.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('overlay/window');
  late MethodChannelOverlayHost host;
  late List<MethodCall> calls;
  var excluded = false;
  var rejectChange = false;

  setUp(() {
    host = MethodChannelOverlayHost();
    calls = [];
    excluded = false;
    rejectChange = false;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
      if (call.method == 'getState') {
        return {
          'topmost': true,
          'interactive': false,
          'excludedFromCapture': excluded,
        };
      }
      if (call.method == 'setExcludedFromCapture') {
        if (rejectChange) {
          throw PlatformException(code: 'DISPLAY_AFFINITY_FAILED', details: 87);
        }
        excluded = call.arguments as bool;
      }
      return null;
    });
  });
  tearDown(
    () =>
        binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  test('startup restores capture exclusion once before completing', () async {
    await host.initialize(excludedFromCapture: true);
    expect(excluded, isTrue);
    expect(host.state.excludedFromCapture, isTrue);
    await host.initialize(excludedFromCapture: true);
    expect(calls.map((call) => call.method), [
      'getState',
      'setExcludedFromCapture',
    ]);
    await host.setInteractive(true);
    await host.setTopmost(false);
    expect(host.state.excludedFromCapture, isTrue);
    expect(host.state.interactive, isTrue);
    expect(host.state.topmost, isFalse);
    await host.setExcludedFromCapture(false);
    expect(excluded, isFalse);
    expect(host.state.excludedFromCapture, isFalse);
    expect(host.state.interactive, isTrue);
  });

  test('default startup leaves capture enabled normally', () async {
    await host.initialize();
    expect(host.state.excludedFromCapture, isFalse);
    expect(calls.map((call) => call.method), ['getState']);
  });

  for (final lastMode in [true, false]) {
    test(
      'overlapping hotkey and tray request respect native mode $lastMode',
      () async {
        final pending = Completer<void>();
        var nativeMode = false;
        binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
          call,
        ) async {
          if (call.method == 'getState') return {'interactive': nativeMode};
          if (call.method == 'setInteractive') await pending.future;
          return null;
        });
        await host.initialize();
        final request = host.setInteractive(true);
        final notified = Completer<void>();
        binding.channelBuffers.push(
          channel.name,
          const StandardMethodCodec().encodeMethodCall(
            const MethodCall('interactionChanged', false),
          ),
          (_) => notified.complete(),
        );
        await notified.future;
        nativeMode = lastMode;
        pending.complete();
        await request;
        expect(host.state.interactive, lastMode);
      },
    );
  }

  testWidgets('compact frames settle and stop on return to the editor', (
    tester,
  ) async {
    var shrink = true;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method == 'setChatBounds') return shrink;
      return null;
    });
    await host.initialize();
    const rect = Rect.fromLTWH(-750, 45, 475, 580);
    await host.setChatBounds(rect);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);

    shrink = false;
    await host.setChatBounds(rect);
    expect(tester.binding.hasScheduledFrame, isFalse);
    shrink = true;
    await host.setChatBounds(rect);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isTrue);
    await host.setInteractive(true);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  test('a Windows placement failure permits the next lock to retry', () async {
    var attempts = 0;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method == 'setChatBounds' && ++attempts == 1) {
        throw PlatformException(code: 'PLACEMENT_FAILED');
      }
      return null;
    });
    await host.initialize();
    await host.setChatBounds(null);
    await host.setInteractive(true);
    await host.setInteractive(false);
    await host.setChatBounds(const Rect.fromLTWH(12, 15, 410, 310));
    expect(attempts, 2);
    expect(host.state.interactive, isFalse);
  });

  test('failed native changes preserve the last confirmed state', () async {
    await host.initialize(excludedFromCapture: true);
    rejectChange = true;
    await expectLater(
      host.setExcludedFromCapture(false),
      throwsA(isA<PlatformException>()),
    );
    expect(host.state.excludedFromCapture, isTrue);
    expect(excluded, isTrue);
    rejectChange = false;
    await host.setExcludedFromCapture(false);
    expect(host.state.excludedFromCapture, isFalse);
  });

  test('failed startup can be retried through the setting', () async {
    rejectChange = true;
    await expectLater(
      host.initialize(excludedFromCapture: true),
      throwsA(isA<PlatformException>()),
    );
    expect(host.state.excludedFromCapture, isFalse);
    rejectChange = false;
    await host.setExcludedFromCapture(true);
    expect(host.state.excludedFromCapture, isTrue);
  });
}
