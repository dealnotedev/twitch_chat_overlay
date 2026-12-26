import 'dart:async';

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

Map<String, Object> _display({bool dual = false, bool left = false}) => {
  'left': dual && left ? -1920 : 0,
  'top': 0,
  'width': dual ? 3840 : 1920,
  'height': 1080,
  'scale': 1.0,
  'monitors': [
    {
      'id': 'primary',
      'primary': true,
      'left': 0,
      'top': 0,
      'width': 1920,
      'height': 1080,
    },
    if (dual)
      {
        'id': 'secondary',
        'primary': false,
        'left': left ? -1920 : 1920,
        'top': 0,
        'width': 1920,
        'height': 1080,
      },
  ],
};

void main() {
  setUp(() {
    FakeTray();
  });

  testWidgets('a locked chat keeps its screen bounds when monitors change', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(640, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const channel = MethodChannel('overlay/window');
    final placements = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method == 'setChatBounds') placements.add(call.arguments);
      return call.method == 'getState'
          ? {'topmost': true, 'interactive': false, 'display': _display()}
          : null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OverlaySurface(
          initialLayout: const OverlayLayout(
            left: .5,
            top: .25,
            width: .25,
            height: .5,
          ),
          layoutStore: _Store(),
          overlayHost: MethodChannelOverlayHost(),
          twitchAuth: _Auth(),
          twitchChat: _Chat(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    const bounds = {'left': 960, 'top': 270, 'width': 480, 'height': 540};
    expect(placements, [bounds]);
    await tester.binding.setSurfaceSize(const Size(480, 540));
    await tester.pumpAndSettle();
    final before = tester.getRect(find.byType(ChatPanel));
    expect(before.left, 1);
    expect(before.right, 479);
    tester.binding.channelBuffers.push(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('displayChanged', _display(dual: true)),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(ChatPanel)),
      rectMoreOrLessEquals(before),
    );

    // The virtual desktop moves left, but the compact window stays put.
    tester.binding.channelBuffers.push(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('displayChanged', _display(dual: true, left: true)),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(ChatPanel)),
      rectMoreOrLessEquals(before),
    );
    tester.binding.channelBuffers.push(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('displayChanged', _display()),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(ChatPanel)),
      rectMoreOrLessEquals(before),
    );
    expect(placements, everyElement(bounds));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  for (final resize in [false, true]) {
    testWidgets(
      '${resize ? 'resize' : 'move'} accumulates pointer events within a frame',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1920, 1080));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        const channel = MethodChannel('overlay/window');
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async => call.method == 'getState'
              ? {'topmost': true, 'interactive': true}
              : null,
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: OverlaySurface(
              initialLayout: const OverlayLayout.defaults(),
              layoutStore: _Store(),
              overlayHost: MethodChannelOverlayHost(),
              twitchAuth: _Auth(),
              twitchChat: _Chat(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final panel = find.byType(ChatPanel);
        final start = resize
            ? Offset(
                tester.getRect(panel).right + 1,
                tester.getRect(panel).center.dy,
              )
            : tester.getCenter(find.byKey(const ValueKey('chat-header')));
        final gesture = await tester.startGesture(start);
        await gesture.moveBy(const Offset(25, 0));
        await tester.pump();
        final before = tester.getRect(panel);
        await gesture.moveBy(const Offset(10, 0));
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        final after = tester.getRect(panel);
        await gesture.up();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(
          resize ? after.width - before.width : after.left - before.left,
          closeTo(30, .001),
        );
      },
    );
  }
}

class _Auth extends Fake implements TwitchAuth {
  @override
  TwitchAuthState get state =>
      const TwitchAuthState(status: TwitchAuthStatus.signedOut);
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
  void setEmoteOptions(ThirdPartyEmoteOptions options) {}
  @override
  ChatState get state => const ChatState.idle();
  @override
  Stream<ChatState> get states => const Stream.empty();
  @override
  Future<void> leave() async {}
}

class _Store extends Fake implements OverlayLayoutStore {
  @override
  Future<void> save(OverlayLayout layout) async {}
}
