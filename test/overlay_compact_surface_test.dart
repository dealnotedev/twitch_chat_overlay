import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twitch_chat_overlay/chat/chat_panel.dart';
import 'package:twitch_chat_overlay/emotes/emote_options.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout_store.dart';
import 'package:twitch_chat_overlay/overlay/overlay_surface.dart';
import 'package:twitch_chat_overlay/platform/overlay_host.dart';
import 'package:twitch_chat_overlay/twitch/twitch_auth.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_session.dart';

import 'support/fake_tray.dart';

void main() {
  testWidgets('chat keeps its physical scale on a higher-DPI monitor', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(400, 450);
    await _showOverlay(tester);

    final panel = find.byType(ChatPanel);
    // One desktop pixel for the frame on each side, even with a 150% host.
    expect(tester.getSize(panel), const Size(398, 448));
    expect(
      tester.getRect(panel),
      rectMoreOrLessEquals(
        const Rect.fromLTWH(1 / 1.5, 1 / 1.5, 398 / 1.5, 448 / 1.5),
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('chat keeps its minimum desktop width on a lower-DPI monitor', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 450);
    await _showOverlay(tester, desktopScale: 1.5);
    final panel = find.byType(ChatPanel);
    // 320 logical pixels on the desktop correspond to 480 physical pixels.
    expect(tester.getSize(panel), const Size(318, 298));
    expect(tester.getRect(panel), const Rect.fromLTWH(1.5, 1.5, 477, 447));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('resizing around a mode switch keeps placement and draft', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1600, 900);
    final host = await _showOverlay(tester);
    final panel = find.byType(ChatPanel);
    const desktopPanel = Rect.fromLTWH(401, 226, 398, 448);
    final lock = find.byKey(const ValueKey('lock-overlay'));
    expect(tester.getRect(panel), desktopPanel);
    await host.setInteractive(true);
    await tester.pumpAndSettle();
    final editingPanel = tester.getRect(panel);
    await tester.enterText(find.byType(TextField), 'Unsent draft');
    await tester.tap(lock);
    await tester.pumpAndSettle();
    expect(lock, findsNothing);
    expect(tester.getRect(panel), desktopPanel);

    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(400, 450);
    await tester.pumpAndSettle();
    expect(tester.getSize(panel), const Size(398, 448));
    expect(find.byType(TextField), findsNothing);

    // The host expands before Flutter receives the interaction event.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1600, 900);
    await tester.pumpAndSettle();
    expect(tester.getRect(panel), desktopPanel);
    await host.setInteractive(true);
    await tester.pumpAndSettle();
    expect(tester.getRect(panel), editingPanel);
    expect(find.text('Unsent draft'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}

Future<MethodChannelOverlayHost> _showOverlay(
  WidgetTester tester, {
  double desktopScale = 1,
}) async {
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  const channel = MethodChannel('overlay/window');
  FakeTray();
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (call) async {
    if (call.method != 'getState') return null;
    const bounds = {'left': 0, 'top': 0, 'width': 1600, 'height': 900};
    return {
      'interactive': false,
      'display': {
        ...bounds,
        'scale': desktopScale,
        'monitors': [
          {...bounds, 'id': 'primary', 'primary': true},
        ],
      },
    };
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  final host = MethodChannelOverlayHost();
  await host.initialize();
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: OverlaySurface(
        initialLayout: const OverlayLayout(
          monitorId: 'primary',
          left: .25,
          top: .25,
          width: .25,
          height: .5,
        ),
        layoutStore: _Store(),
        overlayHost: host,
        twitchAuth: _Auth(),
        twitchChat: _Chat(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return host;
}

class _Auth extends Fake implements TwitchAuth {
  @override
  TwitchAuthState get state =>
      const TwitchAuthState(status: TwitchAuthStatus.signedIn);
  @override
  Stream<TwitchAuthState> get states => const Stream.empty();
  @override
  Future<void> initialize() async {}
}

class _Chat extends Fake implements TwitchChatSession {
  @override
  void setNewChatterNotifications(bool enabled) {}

  @override
  void setNewFollowerNotifications(bool enabled) {}
  @override
  void setEmoteOptions(ThirdPartyEmoteOptions value) {}
  @override
  ChatState get state => const ChatState.idle();
  @override
  Stream<ChatState> get states => const Stream.empty();
  @override
  Future<void> leave() async {}
}

class _Store extends Fake implements OverlayLayoutStore {
  @override
  Future<void> save(OverlayLayout value) async {}
}
