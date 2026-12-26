import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/platform/overlay_host.dart';
import 'package:twitch_chat_overlay/platform/overlay_tray.dart';

import 'support/fake_tray.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const hostChannel = MethodChannel('overlay/window');
  late OverlayTray controller;
  late MethodChannelOverlayHost host;
  late FakeTray tray;
  late AppLocalizations ukrainian, english;
  late List<MethodCall> hostCalls;
  late List<String> actions;

  Future<void> requestClose() async {
    await messenger.handlePlatformMessage(
      hostChannel.name,
      hostChannel.codec.encodeMethodCall(const MethodCall('closeRequested')),
      null,
    );
  }

  List<FlutterErrorDetails> captureErrors() {
    final previous = FlutterError.onError;
    final errors = <FlutterErrorDetails>[];
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);
    return errors;
  }

  setUp(() async {
    actions = [];
    hostCalls = [];
    tray = FakeTray();
    tray.onCall = (call) async {
      if (call.method == 'disposeTray') actions.add('dispose');
    };
    ukrainian = await AppLocalizations.delegate.load(const Locale('uk'));
    english = await AppLocalizations.delegate.load(const Locale('en'));
    host = MethodChannelOverlayHost();
    controller = OverlayTray(
      host: host,
      beforeExit: () async => actions.add('save'),
    );
    messenger.setMockMethodCallHandler(hostChannel, (call) async {
      hostCalls.add(call);
      if (call.method == 'close') actions.add('close');
      return null;
    });
    addTearDown(() async {
      if (!tray.methods.contains('disposeTray')) await controller.dispose();
      expect(await tray.action('show'), isFalse);
      hostChannel.setMethodCallHandler(null);
      messenger.setMockMethodCallHandler(hostChannel, null);
    });
    await host.initialize();
    hostCalls.clear();
  });

  test(
    'registers the complete localized menu once on the tray channel',
    () async {
      final registration = controller.initialize(ukrainian);
      expect(controller.initialize(ukrainian), same(registration));
      await registration;
      await controller.updateLocalizations(ukrainian);
      expect(tray.methods, ['setTray']);
      expect(tray.labels, {
        'tooltip': 'Twitch Chat Overlay',
        'hide': 'Приховати оверлей',
        'show': 'Показати оверлей',
        'configure': 'Налаштувати оверлей',
        'update': 'Перевірити оновлення…',
        'exit': 'Вийти',
      });
      expect(hostCalls, isEmpty);
    },
  );

  test('show and hide use the explicit native selection without toggling or unlocking', () async {
    await controller.initialize(ukrainian);
    for (final action in ['hide', 'show', 'show']) {
      expect(await tray.action(action), isTrue);
    }
    expect(hostCalls.map((call) => call.method), everyElement('setVisible'));
    expect(hostCalls.map((call) => call.arguments), [false, true, true]);
    expect(host.state.interactive, isFalse);
    expect(tray.methods, ['setTray']);
  });

  test('unknown or malformed calls cannot trigger actions', () async {
    await controller.initialize(ukrainian);
    await tray.action('doubleClick');
    await tray.send(const MethodCall('exit', 'exit'));
    await tray.send(const MethodCall('trayAction', {'action': 'exit'}));
    await tray.send(const MethodCall('trayAction'));
    expect(hostCalls, isEmpty);
    expect(actions, isEmpty);
  });

  test('configure falls back to unlocking the overlay', () async {
    await controller.initialize(ukrainian);
    await tray.action('configure');
    expect(host.state.interactive, isTrue);
    expect(hostCalls.single.method, 'setInteractive');
    expect(hostCalls.single.arguments, true);
  });

  test(
    'configure uses the settings callback exactly once when supplied',
    () async {
      controller = OverlayTray(
        host: host,
        beforeExit: () async {},
        onConfigure: () async => actions.add('configure'),
      );
      await controller.initialize(ukrainian);
      await tray.action('configure');
      expect(actions, ['configure']);
      expect(hostCalls, isEmpty);
    },
  );

  test(
    'language change during setup updates one live menu and the updater locale',
    () async {
      final ready = Completer<void>();
      tray.onCall = (call) async {
        if (call.method == 'setTray') await ready.future;
      };
      final registration = controller.initialize(ukrainian);
      final refresh = controller.updateLocalizations(english);
      expect(tray.methods, ['setTray']);
      ready.complete();
      await Future.wait([registration, refresh]);
      await controller.updateLocalizations(english);
      expect(tray.methods, ['setTray', 'setTray']);
      expect(tray.labels, {
        'tooltip': 'Twitch Chat Overlay',
        'hide': 'Hide overlay',
        'show': 'Show overlay',
        'configure': 'Configure overlay',
        'update': 'Check for updates…',
        'exit': 'Exit',
      });
      await tray.action('update');
      expect(hostCalls.map((call) => call.method), [
        'setInteractive',
        'openUpdater',
      ]);
      expect(hostCalls.map((call) => call.arguments), [false, 'en']);
    },
  );

  test('updater exits interaction without closing the overlay', () async {
    await controller.initialize(ukrainian);
    await host.setInteractive(true);
    hostCalls.clear();
    await tray.action('update');
    expect(hostCalls.map((call) => call.method), [
      'setInteractive',
      'openUpdater',
    ]);
    expect(hostCalls.map((call) => call.arguments), [false, 'uk']);
    expect(host.state.interactive, isFalse);
    expect(actions, isEmpty);
  });

  test('updater shutdown saves, removes the icon, then closes', () async {
    await controller.initialize(ukrainian);
    await requestClose();
    await pumpEventQueue();
    expect(actions, ['save', 'dispose', 'close']);
    expect(tray.methods, ['setTray', 'disposeTray']);
    expect(tray.calls.last.arguments, isNull);
  });

  test(
    'exit waits for saving and ignores repeated commands and close requests',
    () async {
      final saved = Completer<void>();
      controller = OverlayTray(
        host: host,
        beforeExit: () {
          actions.add('save');
          return saved.future;
        },
      );
      await controller.initialize(ukrainian);
      await tray.action('exit');
      await tray.action('exit');
      await tray.action('configure');
      await tray.action('show');
      await tray.action('update');
      await requestClose();
      await controller.updateLocalizations(english);
      expect(hostCalls, isEmpty);
      expect(actions, ['save']);
      saved.complete();
      await pumpEventQueue();
      await controller.dispose();
      expect(actions, ['save', 'dispose', 'close']);
      expect(tray.methods, ['setTray', 'disposeTray']);
    },
  );

  test('disposal during registration detaches immediately and cancels pending updates', () async {
    final ready = Completer<void>();
    tray.onCall = (call) async {
      if (call.method == 'setTray') await ready.future;
    };
    final registration = controller.initialize(ukrainian);
    final refresh = controller.updateLocalizations(english);
    final disposal = controller.dispose();
    expect(controller.dispose(), same(disposal));
    expect(await tray.action('show'), isFalse);
    ready.complete();
    await Future.wait([registration, refresh, disposal]);
    await requestClose();
    await controller.initialize(english);
    await controller.updateLocalizations(english);
    expect(tray.methods, ['setTray', 'disposeTray']);
    expect(hostCalls, isEmpty);
    expect(actions, isEmpty);
  });

  test(
    'disposing before initialization leaves the channel untouched',
    () async {
      await controller.dispose();
      await controller.initialize(ukrainian);
      expect(tray.calls, isEmpty);
    },
  );

  test(
    'failed registration releases a partial icon and both listeners once',
    () async {
      tray.onCall = (call) async {
        if (call.method == 'setTray') {
          throw PlatformException(code: 'TRAY_FAILED');
        }
      };
      await expectLater(
        controller.initialize(ukrainian),
        throwsA(isA<PlatformException>()),
      );
      await controller.dispose();
      expect(await tray.action('configure'), isFalse);
      await requestClose();
      expect(actions, isEmpty);
      expect(hostCalls, isEmpty);
      expect(tray.methods, ['setTray', 'disposeTray']);
    },
  );

  test('a failed language update can be retried on the same channel', () async {
    await controller.initialize(ukrainian);
    tray.onCall = (call) async => throw PlatformException(code: 'TRAY_FAILED');
    await expectLater(
      controller.updateLocalizations(english),
      throwsA(isA<PlatformException>()),
    );
    tray.onCall = null;
    await controller.updateLocalizations(english);
    expect(tray.methods, ['setTray', 'setTray', 'setTray']);
    await tray.action('update');
    expect(hostCalls.last.arguments, 'en');
  });

  test('a failed save still removes the icon and closes the host', () async {
    final errors = captureErrors();
    controller = OverlayTray(
      host: host,
      beforeExit: () async => throw StateError('save failed'),
    );
    await controller.initialize(ukrainian);
    await tray.action('exit');
    await pumpEventQueue();
    expect(actions, ['dispose', 'close']);
    expect(errors.single.exception, isA<StateError>());
  });

  test('native disposal errors cannot prevent closing the host', () async {
    final errors = captureErrors();
    await controller.initialize(ukrainian);
    tray.onCall = (call) async =>
        throw PlatformException(code: 'DISPOSE_FAILED');
    await tray.action('exit');
    await pumpEventQueue();
    expect(actions, ['save', 'close']);
    expect(tray.methods, ['setTray', 'disposeTray']);
    expect(errors.single.exception, isA<PlatformException>());
  });
}
