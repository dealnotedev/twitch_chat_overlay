import 'package:twitch_chat_overlay/emotes/emote_options.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:observable_state/observable_state.dart';
import 'package:twitch_chat_overlay/chat/chat_panel.dart';
import 'package:twitch_chat_overlay/chat/gif_playback.dart';
import 'package:twitch_chat_overlay/overlay/gif_playback_control.dart';
import 'package:twitch_chat_overlay/chat/viewer_count.dart';
import 'package:twitch_chat_overlay/chat/chat_composer.dart';
import 'package:twitch_chat_overlay/chat/chat_item.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/overlay/compact_switch.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout_store.dart';
import 'package:twitch_chat_overlay/overlay/overlay_surface.dart';
import 'package:twitch_chat_overlay/platform/overlay_host.dart';
import 'package:twitch_chat_overlay/twitch/twitch_auth.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_session.dart';

import 'support/fake_tray.dart';

void main() {
  setUp(() {
    FakeTray();
  });

  testWidgets('sign in exits interactive mode before starting authorization', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const hostChannel = MethodChannel('overlay/window');
    final messenger = tester.binding.defaultBinaryMessenger;
    final locked = Completer<void>();
    final host = MethodChannelOverlayHost();
    final authState = ObservableValue(
      current: const TwitchAuthState(status: TwitchAuthStatus.signedOut),
    );
    addTearDown(authState.dispose);
    final auth = _Auth(source: authState);
    final layoutStore = _LayoutStore();
    final interactionRequests = <bool>[];
    messenger.setMockMethodCallHandler(hostChannel, (call) async {
      if (call.method == 'getState') {
        return {'topmost': true, 'interactive': true};
      }
      if (call.method == 'setInteractive') {
        interactionRequests.add(call.arguments as bool);
        await locked.future;
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(hostChannel, null);
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OverlaySurface(
          initialLayout: const OverlayLayout.defaults(),
          layoutStore: layoutStore,
          overlayHost: host,
          twitchAuth: auth,
          twitchChat: _Chat(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(host.state.interactive, isTrue);

    expect(find.byType(Slider), findsNothing);
    await tester.tap(find.byKey(const ValueKey('settings-toggle')));
    await tester.pumpAndSettle();
    final followers = tester.widget<CompactSwitch>(
      find.byKey(const ValueKey('new-follower-notifications-switch')),
    );
    expect(followers.value, isFalse);
    expect(followers.onChanged, isNull);
    expect(auth.signInCalled, isFalse);
    final transparencySlider = find.byKey(
      const ValueKey('content-transparency-slider'),
    );
    final contentOpacity = find.byKey(const ValueKey('chat-content-opacity'));
    for (final transparency in [0.5, 1.0, 0.0]) {
      tester.widget<Slider>(transparencySlider).onChanged!(transparency);
      await tester.pump();
      tester.widget<Slider>(transparencySlider).onChangeEnd!(transparency);
      expect(tester.widget<Opacity>(contentOpacity).opacity, 1 - transparency);
      expect(layoutStore.saved!.contentOpacity, 1 - transparency);
      expect(layoutStore.saved!.backgroundOpacity, 0.85);
      expect(
        find.ancestor(of: transparencySlider, matching: find.byType(Opacity)),
        findsNothing,
      );
    }

    final fontSlider = find.byKey(const ValueKey('chat-font-size-slider'));
    tester.widget<Slider>(fontSlider).onChanged!(18.75);
    await tester.pump();
    expect(
      tester.widget<ChatPanel>(find.byType(ChatPanel)).chatFontSize,
      18.75,
    );
    tester.widget<Slider>(fontSlider).onChangeEnd!(18.75);
    expect(layoutStore.saved!.chatFontSize, 18.75);
    expect(find.text('18.75'), findsOneWidget);

    final weightSlider = find.byKey(const ValueKey('chat-font-weight-slider'));
    tester.widget<Slider>(weightSlider).onChanged!(800);
    await tester.pump();
    expect(
      tester.widget<ChatPanel>(find.byType(ChatPanel)).chatFontWeight,
      800,
    );
    tester.widget<Slider>(weightSlider).onChangeEnd!(800);
    expect(layoutStore.saved!.chatFontWeight, 800);
    expect(layoutStore.saved!.chatFontSize, 18.75);
    expect(find.text('800'), findsOneWidget);

    final gifControl = find.byType(GifPlaybackControl);
    expect(tester.widget<GifPlaybackControl>(gifControl).playCount, -1);
    await tester.ensureVisible(gifControl);
    await tester.tap(
      find.descendant(
        of: gifControl,
        matching: find.widgetWithIcon(IconButton, Icons.add_rounded),
      ),
    );
    await tester.pump();
    expect(layoutStore.saved!.gifPlayCount, 0);
    expect(GifPlayback.countOf(tester.element(find.byType(ChatPanel))), 0);

    await tester.tap(find.text('Sign in with Twitch'));
    await tester.pump();
    expect(interactionRequests, [false]);
    expect(auth.signInCalled, isFalse);

    locked.complete();
    await tester.pumpAndSettle();
    expect(host.state.interactive, isFalse);
    expect(
      tester.widget<ChatPanel>(find.byType(ChatPanel)).interactive,
      isFalse,
    );
    expect(auth.signInCalled, isTrue);
    expect(auth.authorization.isCompleted, isFalse);

    authState.set(
      TwitchAuthState(
        status: TwitchAuthStatus.authorizing,
        devicePrompt: TwitchDevicePrompt(
          userCode: 'ABCD1234',
          verificationUri: Uri.https('www.twitch.tv', '/activate'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ABCD1234'), findsOneWidget);
    expect(find.text('Open Twitch in browser'), findsNothing);
    expect(find.text('Cancel sign-in'), findsNothing);

    await host.setInteractive(true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Twitch in browser'));
    await tester.tap(find.text('Cancel sign-in'));
    expect(auth.browserOpens, 1);
    expect(auth.cancellations, 1);
    await host.setInteractive(false);

    auth.authorization.complete();
    await tester.pump();
    expect(host.state.interactive, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
  testWidgets(
    'locked signed-in chat fills the frame and retains connection status',
    (tester) async {
      const viewport = Size(1920, 1080);
      const layout = OverlayLayout.defaults();
      await tester.binding.setSurfaceSize(viewport);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final semantics = tester.ensureSemantics();

      const hostChannel = MethodChannel('overlay/window');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        hostChannel,
        (call) async => call.method == 'getState'
            ? {'topmost': true, 'interactive': false}
            : null,
      );
      addTearDown(() {
        messenger.setMockMethodCallHandler(hostChannel, null);
      });
      // Like the real services, state changes before its notification.
      final authUpdates = ObservableValue<TwitchAuthState>(
        current: const TwitchAuthState(status: TwitchAuthStatus.signedIn),
      );
      final chatUpdates = ObservableValue<ChatState>(
        current: const ChatState(
          status: ChatConnectionStatus.connected,
          viewerCount: 1234,
          items: [],
        ),
        sync: false,
      );
      addTearDown(authUpdates.dispose);
      addTearDown(chatUpdates.dispose);
      final host = MethodChannelOverlayHost();
      final layoutStore = _LayoutStore();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OverlaySurface(
            initialLayout: layout,
            layoutStore: layoutStore,
            overlayHost: host,
            twitchAuth: _Auth(source: authUpdates),
            twitchChat: _Chat(source: chatUpdates),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final frame = layout.resolve(viewport).deflate(1);
      final chatArea = find.byKey(const ValueKey('chat-message-area'));
      expect(find.text('TWITCH CHAT'), findsNothing);
      expect(tester.getRect(find.byType(ChatPanel)), frame);
      expect(tester.getRect(chatArea), frame);
      expect(find.bySemanticsLabel('Chat connected'), findsOneWidget);
      final dot = find.byKey(const ValueKey('chat-connected-dot'));
      final indicator = tester.getRect(dot);
      expect(indicator.size, const Size(7, 7));
      final statusRow = find.byKey(const ValueKey('chat-status-row'));
      final viewers = find.byType(ViewerCount);
      expect(find.descendant(of: statusRow, matching: viewers), findsOneWidget);
      expect(find.descendant(of: statusRow, matching: dot), findsOneWidget);
      expect(tester.widget<ViewerCount>(viewers).count, 1234);
      expect(find.text('1,234'), findsOneWidget);
      expect(find.bySemanticsLabel('Viewers: 1,234'), findsOneWidget);
      expect(tester.getRect(statusRow).top - frame.top, closeTo(8, 0.001));
      expect(tester.getCenter(viewers).dy, closeTo(indicator.center.dy, 0.001));
      expect(indicator.left - tester.getRect(viewers).right, closeTo(8, 0.001));
      expect(frame.right - indicator.right, closeTo(8, 0.001));
      final decoration =
          tester.widget<Container>(dot).decoration as BoxDecoration;
      expect(decoration.color, const Color(0xFF52D273));
      expect(decoration.shape, BoxShape.circle);
      expect(
        find.text('No recent messages.\nNew messages will appear here.'),
        findsOneWidget,
      );

      await host.setInteractive(true);
      await tester.pumpAndSettle();
      expect(find.text('TWITCH CHAT'), findsOneWidget);
      expect(find.byType(Slider), findsNothing);
      await tester.tap(find.byKey(const ValueKey('settings-toggle')));
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsNWidgets(4));
      expect(find.byTooltip('Lock overlay'), findsOneWidget);
      expect(find.byType(ChatComposer), findsOneWidget);
      for (final size in [
        viewport,
        const Size(1280, 720),
        const Size(2560, 1440),
        viewport,
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(ChatComposer)).bottom,
          closeTo(layout.resolve(size).deflate(2).bottom, 0.001),
          reason:
              'The composer must stay at the bottom of the overlay at $size.',
        );
        await tester.ensureVisible(find.text('Connection indicator'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(find.bySemanticsLabel('Chat connected'), findsNothing);
      await tester.tap(find.byTooltip('Lock overlay'));
      await tester.pumpAndSettle();
      expect(find.text('TWITCH CHAT'), findsNothing);
      expect(tester.getRect(chatArea), frame);

      final notice = ChatNotice(
        id: 'retained',
        receivedAt: DateTime.now(),
        noticeType: 'announcement',
        systemMessage: 'Retained chat message',
        userName: null,
        color: null,
        badges: const [],
        fragments: const [],
      );
      // Toggle each component through settings, then check the locked overlay.
      for (final flags in [
        (false, true),
        (true, false),
        (false, false),
        (true, true),
      ]) {
        await host.setInteractive(true);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('settings-toggle')));
        await tester.pumpAndSettle();
        for (final (key, value) in [
          ('viewer-count-switch', flags.$1),
          ('connection-indicator-switch', flags.$2),
        ]) {
          final control = find.byKey(ValueKey(key));
          if (tester.widget<CompactSwitch>(control).value != value) {
            await tester.ensureVisible(control);
            await tester.pumpAndSettle();
            await tester.tap(control);
            await tester.pumpAndSettle();
          }
          expect(tester.widget<CompactSwitch>(control).value, value);
        }
        expect(layoutStore.saved!.showViewerCount, flags.$1);
        expect(layoutStore.saved!.showConnectionIndicator, flags.$2);
        expect(
          find.byKey(const ValueKey('chat-header-connection-indicator')),
          findsOneWidget,
        );
        await host.setInteractive(false);
        await tester.pumpAndSettle();
        expect(
          find.byType(ViewerCount),
          flags.$1 ? findsOneWidget : findsNothing,
        );
        expect(dot, flags.$2 ? findsOneWidget : findsNothing);
        expect(statusRow, flags.$1 || flags.$2 ? findsOneWidget : findsNothing);
        expect(tester.getRect(chatArea), frame);
        if (flags == (false, false)) {
          chatUpdates.set(
            ChatState(
              status: ChatConnectionStatus.reconnecting,
              items: [notice],
            ),
          );
          await tester.pumpAndSettle();
          expect(find.bySemanticsLabel('reconnecting'), findsNothing);
          await host.setInteractive(true);
          await tester.pumpAndSettle();
          expect(find.text('reconnecting'), findsOneWidget);
          await host.setInteractive(false);
          chatUpdates.set(
            const ChatState(
              status: ChatConnectionStatus.connected,
              viewerCount: 1234,
              items: [],
            ),
          );
          await tester.pumpAndSettle();
        }
      }
      for (final entry in {
        ChatConnectionStatus.connecting: 'Connecting to EventSub…',
        ChatConnectionStatus.reconnecting: 'reconnecting',
        ChatConnectionStatus.failure: 'Could not connect to chat',
        ChatConnectionStatus.idle: 'Waiting for connection…',
        ChatConnectionStatus.connected: 'Chat connected',
      }.entries) {
        chatUpdates.set(ChatState(status: entry.key, items: [notice]));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel(entry.value), findsOneWidget);
        expect(find.text('Retained chat message'), findsOneWidget);
        expect(
          find.text('No recent messages.\nNew messages will appear here.'),
          findsNothing,
        );
        expect(find.text('TWITCH CHAT'), findsNothing);
        expect(tester.getRect(chatArea), frame);
      }

      chatUpdates.set(
        const ChatState(status: ChatConnectionStatus.connected, items: []),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No recent messages.\nNew messages will appear here.'),
        findsNothing,
      );
      chatUpdates.set(
        const ChatState(status: ChatConnectionStatus.failure, items: []),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No recent messages.\nNew messages will appear here.'),
        findsNothing,
      );
      expect(find.text('Could not connect to chat'), findsOneWidget);

      authUpdates.set(
        const TwitchAuthState(status: TwitchAuthStatus.signedOut),
      );
      await tester.pumpAndSettle();
      expect(find.text('TWITCH CHAT'), findsOneWidget);
      expect(find.bySemanticsLabel('Chat connected'), findsNothing);
      expect(
        tester.getRect(find.byType(ChatPanel)).top,
        tester.getRect(find.byKey(const ValueKey('chat-header'))).bottom,
      );
      await host.setInteractive(true);
      await tester.pumpAndSettle();
      expect(find.text('TWITCH CHAT'), findsOneWidget);
      expect(find.byType(Slider), findsNothing);
      await tester.tap(find.byKey(const ValueKey('settings-toggle')));
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsNWidgets(4));
      expect(find.text('Sign in with Twitch'), findsOneWidget);
      expect(tester.takeException(), isNull);
      semantics.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}

class _Auth extends Fake implements TwitchAuth {
  _Auth({
    this.source = const Observable.value(
      TwitchAuthState(status: TwitchAuthStatus.signedOut),
    ),
  });

  final Observable<TwitchAuthState> source;
  final authorization = Completer<void>();
  bool signInCalled = false;
  int browserOpens = 0;
  int cancellations = 0;

  @override
  TwitchAuthState get state => source.current;

  @override
  Stream<TwitchAuthState> get states => source.changes;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> signIn() {
    signInCalled = true;
    return authorization.future;
  }

  @override
  Future<void> openVerificationPage() async => browserOpens++;

  @override
  Future<void> cancelSignIn() async => cancellations++;
}

class _Chat extends Fake implements TwitchChatSession {
  @override
  void setNewChatterNotifications(bool enabled) {}

  @override
  void setNewFollowerNotifications(bool enabled) {}

  @override
  void setEmoteOptions(ThirdPartyEmoteOptions options) {}

  _Chat({this.source = const Observable.value(ChatState.idle())});

  final Observable<ChatState> source;
  @override
  ChatState get state => source.current;

  @override
  Stream<ChatState> get states => source.changes;

  @override
  Future<void> leave() async {}
}

class _LayoutStore extends Fake implements OverlayLayoutStore {
  OverlayLayout? saved;

  @override
  Future<void> save(OverlayLayout layout) async {
    saved = layout;
  }
}
