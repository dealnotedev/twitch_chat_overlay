import 'package:twitch_chat_overlay/emotes/emote_options.dart';

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twitch_chat_overlay/l10n/locale_view_model.dart';
import 'package:twitch_chat_overlay/main.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout_store.dart';
import 'package:twitch_chat_overlay/overlay/overlay_surface.dart';
import 'package:twitch_chat_overlay/platform/overlay_host.dart';
import 'package:twitch_chat_overlay/twitch/twitch_auth.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_session.dart';

import 'support/fake_tray.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    await (FontLoader('Inter')
          ..addFont(rootBundle.load('assets/fonts/inter/Inter-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/inter/Inter-SemiBold.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  test('restores supported locales and defaults to Ukrainian', () async {
    for (final stored in [null, 'uk', 'en', 'de']) {
      SharedPreferences.setMockInitialValues({LocaleViewModel.key: ?stored});
      final settings = await LocaleViewModel.load();
      expect(
        settings.locale.current.languageCode,
        stored == 'en' ? 'en' : 'uk',
      );
      settings.dispose();
    }
  });
  test('rapid switches persist the final language across restarts', () async {
    final settings = await LocaleViewModel.load();
    addTearDown(settings.dispose);
    await Future.wait([settings.cycle(), settings.cycle(), settings.cycle()]);
    await settings.flush();
    final reopened = await LocaleViewModel.load();
    addTearDown(reopened.dispose);
    expect(reopened.locale.current, const Locale('en'));
  });
  testWidgets(
    'header cycles locale, saves it and updates tray without restarting chat',
    (tester) async {
      tester.view.physicalSize = const Size(900, 650);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const channel = MethodChannel('overlay/window');
      final tray = FakeTray();
      final store = _LayoutStore();
      var closed = false;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getState') {
          return {'interactive': true, 'topmost': true};
        }
        if (call.method == 'close') closed = true;
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
      });
      final settings = await LocaleViewModel.load();
      final host = MethodChannelOverlayHost();
      final auth = _Auth();
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: TwitchChatOverlayApp(
            localeViewModel: settings,
            initialLayout: const OverlayLayout.defaults(),
            layoutStore: store,
            overlayHost: host,
            twitchAuth: auth,
            twitchChat: _Chat(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final originalSurface = tester.state(find.byType(OverlaySurface));
      expect(tray.methods, ['setTray']);
      expect(tray.labels['hide'], 'Приховати оверлей');
      final toggle = find.byKey(const ValueKey('locale-toggle'));
      expect(
        find.descendant(of: toggle, matching: find.text('UK')),
        findsOneWidget,
      );
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await settings.flush();
      expect(
        find.descendant(of: toggle, matching: find.text('EN')),
        findsOneWidget,
      );
      expect(find.text('Sign in with Twitch'), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getString(LocaleViewModel.key),
        'en',
      );
      expect(tray.labels['hide'], 'Hide overlay');
      expect(tray.labels['show'], 'Show overlay');
      expect(tester.state(find.byType(OverlaySurface)), same(originalSurface));
      expect(auth.initializations, 1);
      expect(tray.methods, ['setTray', 'setTray']);
      expect(tester.takeException(), null);
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/previews/language-toggle.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await host.setInteractive(false);
      await tester.pumpAndSettle();
      expect(toggle, findsNothing);
      await host.setInteractive(true);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await settings.flush();
      final reopened = await LocaleViewModel.load();
      expect(reopened.locale.current, const Locale('uk'));
      reopened.dispose();
      expect(tray.labels['hide'], 'Приховати оверлей');
      expect(tray.methods, ['setTray', 'setTray', 'setTray']);

      // The same menu is still connected, and closing waits for the layout.
      final previousSaves = store.saves;
      final saving = store.saving = Completer<void>();
      expect(await tray.action('exit'), isTrue);
      await tester.pump();
      expect(store.saves, previousSaves + 1);
      expect(closed, isFalse);
      expect(tray.methods.last, 'setTray');
      saving.complete();
      await tester.pump();
      // Stream subscription cancellation can complete outside the fake clock.
      await tester.runAsync(() => pumpEventQueue(times: 1));
      await tester.pumpAndSettle();
      expect(closed, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(tray.methods, ['setTray', 'setTray', 'setTray', 'disposeTray']);
      settings.dispose();
    },
  );
}

class _Auth extends Fake implements TwitchAuth {
  int initializations = 0;
  @override
  TwitchAuthState get state =>
      const TwitchAuthState(status: TwitchAuthStatus.signedOut);
  @override
  Stream<TwitchAuthState> get states => const Stream.empty();
  @override
  Future<void> initialize() async {
    initializations++;
  }
}

class _Chat extends Fake implements TwitchChatSession {
  @override
  void setNewChatterNotifications(bool enabled) {}

  @override
  void setNewFollowerNotifications(bool enabled) {}

  @override
  void setEmoteOptions(ThirdPartyEmoteOptions options) {}

  @override
  ChatState get state => const ChatState.idle();
  @override
  Stream<ChatState> get states => const Stream.empty();
  @override
  Future<void> leave() async {}
}

class _LayoutStore extends Fake implements OverlayLayoutStore {
  int saves = 0;
  Completer<void>? saving;

  @override
  Future<void> save(OverlayLayout layout) async {
    saves++;
    await saving?.future;
  }
}
