import 'dart:async';

import 'package:twitch_chat_overlay/emotes/emote_options.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:observable_state/observable_state.dart';
import 'package:twitch_chat_overlay/chat/chat_panel.dart';
import 'package:twitch_chat_overlay/chat/notification_settings.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/overlay/compact_switch.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout_store.dart';
import 'package:twitch_chat_overlay/overlay/overlay_surface.dart';
import 'package:twitch_chat_overlay/platform/overlay_host.dart';
import 'package:twitch_chat_overlay/twitch/twitch_auth.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_session.dart';
import 'package:twitch_chat_overlay/twitch/twitch_token.dart';

import 'support/fake_tray.dart';

void main() {
  testWidgets(
    'settings preserve chat and draft, dismiss, and reopen from tray',
    (tester) async {
      const viewport = Size(1200, 900);
      await tester.binding.setSurfaceSize(viewport);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const hostChannel = MethodChannel('overlay/window');
      final messenger = tester.binding.defaultBinaryMessenger;
      final tray = FakeTray();
      final captureCalls = <bool>[];
      messenger.setMockMethodCallHandler(hostChannel, (call) async {
        if (call.method == 'setExcludedFromCapture') {
          captureCalls.add(call.arguments as bool);
        }
        return call.method == 'getState'
            ? {'topmost': true, 'interactive': false}
            : null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(hostChannel, null);
      });
      final host = MethodChannelOverlayHost();
      final store = _LayoutStore();
      final chat = _Chat();
      const initialEvents = ChatNotificationSettings(powerUps: false);
      ChatNotificationSettings panelNotifications() =>
          tester.widget<ChatPanel>(find.byType(ChatPanel)).notificationSettings;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OverlaySurface(
            initialLayout: const OverlayLayout(
              left: .64,
              top: .08,
              width: .32,
              height: .8,
              notificationSettings: initialEvents,
              emoteOptions: ThirdPartyEmoteOptions(betterTtv: true),
            ),
            layoutStore: store,
            overlayHost: host,
            twitchAuth: _Auth(),
            twitchChat: chat,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final gear = find.byKey(const ValueKey('settings-toggle'));
      final panel = find.byKey(const ValueKey('overlay-settings-panel'));
      expect(gear, findsNothing);
      expect(chat.followRetries, 0);
      expect(panelNotifications(), initialEvents);
      // This is the event emitted by the global native hotkey.
      const codec = StandardMethodCodec();
      tester.binding.channelBuffers.push(
        'overlay/window',
        codec.encodeMethodCall(const MethodCall('interactionChanged', true)),
        (_) {},
      );
      await tester.pumpAndSettle();
      expect(gear, findsOneWidget);
      expect(panel, findsNothing);
      final chatRect = tester.getRect(find.byType(ChatPanel));
      await tester.enterText(find.byType(TextField), 'Keep this draft');
      await tester.tap(gear);
      await tester.pumpAndSettle();
      expect(panel, findsOneWidget);
      expect(tester.getRect(find.byType(ChatPanel)), chatRect);
      expect(tester.getRect(panel).right, lessThan(chatRect.left));
      expect(chat.options, const ThirdPartyEmoteOptions(betterTtv: true));
      final capture = find.byKey(const ValueKey('capture-exclusion-switch'));
      await tester.ensureVisible(capture);
      await tester.pumpAndSettle();
      await tester.tap(capture);
      await tester.pumpAndSettle();
      expect(captureCalls, [true]);
      expect(host.state.excludedFromCapture, isTrue);
      expect(store.saved!.excludedFromCapture, isTrue);
      expect(find.text('Keep this draft'), findsOneWidget);
      final sevenTv = find.byKey(const ValueKey('integration-7tv'));
      final notifications = find.byKey(
        const ValueKey('new-chatter-notifications-switch'),
      );
      await tester.ensureVisible(notifications);
      await tester.pumpAndSettle();
      await tester.tap(notifications);
      await tester.pumpAndSettle();
      expect(chat.notificationsEnabled, isTrue);
      expect(store.saved!.newChatterNotifications, isTrue);
      final withChatters = initialEvents.copyWith(newChatters: true);
      expect(panelNotifications(), withChatters);
      final followers = find.byKey(
        const ValueKey('new-follower-notifications-switch'),
      );
      chat.snapshot.set(
        const ChatState(
          status: ChatConnectionStatus.idle,
          items: [],
          followIssue: FollowIssue.authorizationRequired,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<CompactSwitch>(followers).value, isFalse);
      expect(tester.widget<CompactSwitch>(followers).onChanged, isNull);
      expect(store.saved!.newFollowerNotifications, isTrue);
      expect(find.text('Reconnect Twitch'), findsOneWidget);
      // Missing follow access must not block changes to other notifications.
      Future<void> toggleEvent(
        String key,
        ChatNotificationSettings expected,
      ) async {
        final control = find.byKey(ValueKey(key));
        await tester.ensureVisible(control);
        await tester.pumpAndSettle();
        await tester.tap(control);
        await tester.pumpAndSettle();
        expect(panelNotifications(), expected);
        expect(store.saved!.notificationSettings, expected);
        expect(store.saved!.newChatterNotifications, isTrue);
        expect(store.saved!.newFollowerNotifications, isTrue);
        expect(tester.widget<CompactSwitch>(followers).onChanged, isNull);
      }

      final noRaids = withChatters.copyWith(raids: false);
      await toggleEvent('raid-notifications-switch', noRaids);
      final noSubscriptions = noRaids.copyWith(subscriptions: false);
      await toggleEvent('subscription-notifications-switch', noSubscriptions);
      final noRewards = noSubscriptions.copyWith(channelPointsRewards: false);
      await toggleEvent('channel-points-notifications-switch', noRewards);
      final withPowerUps = noRewards.copyWith(powerUps: true);
      await toggleEvent('power-up-notifications-switch', withPowerUps);
      chat.snapshot.set(const ChatState.idle());
      await tester.pumpAndSettle();
      expect(find.text('Reconnect Twitch'), findsNothing);
      expect(tester.widget<CompactSwitch>(followers).value, isTrue);
      await tester.ensureVisible(followers);
      await tester.pumpAndSettle();
      await tester.tap(followers);
      await tester.pumpAndSettle();
      expect(chat.followRetries, 0);
      expect(store.saved!.newFollowerNotifications, isFalse);
      final finalEvents = withPowerUps.copyWith(newFollowers: false);
      expect(panelNotifications(), finalEvents);
      expect(chat.notificationsEnabled, isTrue);
      expect(store.saved!.newChatterNotifications, isTrue);
      final bttv = find.byKey(const ValueKey('integration-bttv'));
      await tester.ensureVisible(sevenTv);
      await tester.pumpAndSettle();
      await tester.tap(sevenTv);
      await tester.pumpAndSettle();
      expect(
        chat.options,
        const ThirdPartyEmoteOptions(sevenTv: true, betterTtv: true),
      );
      expect(store.saved!.emoteOptions, chat.options);
      expect(store.saved!.excludedFromCapture, isTrue);
      await tester.ensureVisible(bttv);
      await tester.pumpAndSettle();
      await tester.tap(bttv);
      await tester.pumpAndSettle();
      expect(chat.options, const ThirdPartyEmoteOptions(sevenTv: true));
      expect(store.saved!.emoteOptions, chat.options);
      // Escape must close settings even when focus returns to the composer.
      await tester.tap(find.byType(TextField));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      expect(find.text('Keep this draft'), findsOneWidget);
      expect(host.state.interactive, isTrue);
      await tester.tap(gear);
      await tester.pumpAndSettle();
      await tester.tap(gear);
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      await tester.tap(gear);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('close-settings')));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      await tester.tap(gear);
      await tester.pumpAndSettle();
      // Moving the chat moves the companion panel and can swap its side.
      await tester.drag(
        find.byKey(const ValueKey('chat-header')),
        const Offset(-620, 0),
      );
      await tester.pumpAndSettle();
      final movedChat = tester.getRect(find.byType(ChatPanel));
      expect(movedChat.size, chatRect.size);
      expect(tester.getRect(panel).left, greaterThan(movedChat.right));
      final opacitySlider = find.byKey(
        const ValueKey('content-transparency-slider'),
      );
      tester.widget<Slider>(opacitySlider).onChanged!(1);
      await tester.pump();
      // Locking saves even a control gesture interrupted before onChangeEnd.
      await tester.tap(find.byTooltip('Lock overlay'));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      expect(store.saved!.contentOpacity, 0);
      await host.setInteractive(true);
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      await host.setInteractive(false);
      await tester.pumpAndSettle();
      expect(await tray.action('configure'), isTrue);
      await tester.pumpAndSettle();
      expect(host.state.interactive, isTrue);
      expect(panel, findsOneWidget);
      expect(tester.widget<Slider>(opacitySlider).value, 1);
      expect(tester.widget<CompactSwitch>(followers).value, isFalse);
      expect(chat.followRetries, 0);
      expect(panelNotifications(), finalEvents);
      expect(store.saved!.notificationSettings, finalEvents);
      await tester.ensureVisible(capture);
      await tester.pumpAndSettle();
      expect(tester.widget<CompactSwitch>(capture).value, isTrue);
      await tester.tap(capture);
      await tester.pumpAndSettle();
      expect(captureCalls, [true, false]);
      expect(host.state.excludedFromCapture, isFalse);
      expect(store.saved!.excludedFromCapture, isFalse);
      expect(
        find.ancestor(of: panel, matching: find.byType(Opacity)),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('only re-enabling unavailable follow notifications retries', (
    tester,
  ) async {
    const channel = MethodChannel('overlay/window');
    FakeTray();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getState') {
        return {'topmost': true, 'interactive': true};
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final chat = _Chat();
    chat.snapshot.set(
      const ChatState(
        status: ChatConnectionStatus.connected,
        items: [],
        followIssue: FollowIssue.unavailable,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OverlaySurface(
          initialLayout: const OverlayLayout.defaults(),
          layoutStore: _LayoutStore(),
          overlayHost: MethodChannelOverlayHost(),
          twitchAuth: _Auth(),
          twitchChat: chat,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-toggle')));
    await tester.pumpAndSettle();

    Future<void> toggle(String key) async {
      final control = find.byKey(ValueKey(key));
      await tester.ensureVisible(control);
      await tester.pumpAndSettle();
      await tester.tap(control);
      await tester.pumpAndSettle();
    }

    const followers = 'new-follower-notifications-switch';
    expect(chat.followRetries, 0);
    await toggle('raid-notifications-switch');
    expect(chat.followRetries, 0);
    await toggle(followers);
    expect(chat.followRetries, 0);
    await toggle(followers);
    expect(chat.followRetries, 1);
    chat.snapshot.set(
      const ChatState(status: ChatConnectionStatus.connected, items: []),
    );
    await tester.pumpAndSettle();
    await toggle(followers);
    await toggle(followers);
    expect(chat.followRetries, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('capture changes save only after success and allow retry', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const channel = MethodChannel('overlay/window');
    FakeTray();
    final messenger = tester.binding.defaultBinaryMessenger;
    var change = Completer<void>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getState') {
        return {'topmost': true, 'interactive': true};
      }
      if (call.method == 'setExcludedFromCapture') await change.future;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final host = MethodChannelOverlayHost();
    final store = _LayoutStore();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OverlaySurface(
          initialLayout: const OverlayLayout.defaults(),
          layoutStore: store,
          overlayHost: host,
          twitchAuth: _Auth(),
          twitchChat: _Chat(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-toggle')));
    await tester.pumpAndSettle();
    final capture = find.byKey(const ValueKey('capture-exclusion-switch'));
    await tester.ensureVisible(capture);
    await tester.pumpAndSettle();
    await tester.tap(capture);
    await tester.pumpAndSettle();
    expect(tester.widget<CompactSwitch>(capture).onChanged, isNull);
    expect(store.saved, isNull);
    change.completeError(PlatformException(code: 'DISPLAY_AFFINITY_FAILED'));
    await tester.pumpAndSettle();
    expect(tester.widget<CompactSwitch>(capture).value, isFalse);
    expect(host.state.excludedFromCapture, isFalse);
    expect(store.saved, isNull);
    expect(find.textContaining("Windows couldn't"), findsOneWidget);
    change = Completer<void>()..complete();
    await tester.tap(capture);
    await tester.pumpAndSettle();
    expect(tester.widget<CompactSwitch>(capture).value, isTrue);
    expect(store.saved!.excludedFromCapture, isTrue);
    expect(find.textContaining("Windows couldn't"), findsNothing);
    // A rejected disable keeps the enabled state and saved preference.
    change = Completer<void>();
    await tester.tap(capture);
    await tester.pumpAndSettle();
    change.completeError(PlatformException(code: 'DISPLAY_AFFINITY_FAILED'));
    await tester.pumpAndSettle();
    expect(tester.widget<CompactSwitch>(capture).value, isTrue);
    expect(host.state.excludedFromCapture, isTrue);
    expect(store.saved!.excludedFromCapture, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}

class _Auth extends Fake implements TwitchAuth {
  @override
  final state = TwitchAuthState(
    status: TwitchAuthStatus.signedIn,
    token: TwitchToken(
      accessToken: 'test',
      refreshToken: 'refresh',
      clientId: 'client',
      userId: 'owner',
      userLogin: 'owner',
      scopes: TwitchAuthClient.authorizationScopes,
      expiresAt: DateTime.utc(2030),
    ),
  );
  @override
  Stream<TwitchAuthState> get states => const Stream.empty();
  @override
  Future<void> initialize() async {}
}

class _Chat extends Fake implements TwitchChatSession {
  _Chat() {
    addTearDown(snapshot.dispose);
  }

  final snapshot = ObservableValue<ChatState>(current: const ChatState.idle());
  ThirdPartyEmoteOptions? options;
  bool notificationsEnabled = false;
  int followRetries = 0;

  @override
  void retryFollowSubscription() => followRetries++;

  @override
  void setNewChatterNotifications(bool enabled) =>
      notificationsEnabled = enabled;

  @override
  void setEmoteOptions(ThirdPartyEmoteOptions value) => options = value;

  @override
  ChatState get state => snapshot.current;
  @override
  Stream<ChatState> get states => snapshot.changes;
  @override
  Future<void> leave() async {}
}

class _LayoutStore extends Fake implements OverlayLayoutStore {
  OverlayLayout? saved;
  @override
  Future<void> save(OverlayLayout value) async => saved = value;
}
