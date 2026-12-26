import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:observable_state/observable_state.dart';
import 'package:twitch_chat_overlay/emotes/emote_options.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout_store.dart';
import 'package:twitch_chat_overlay/overlay/overlay_view_model.dart';
import 'package:twitch_chat_overlay/platform/overlay_display.dart';
import 'package:twitch_chat_overlay/platform/overlay_host.dart';
import 'package:twitch_chat_overlay/twitch/twitch_auth.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_session.dart';

void main() {
  test('locked placement follows the saved monitor across disconnects without writes', () {
    const primary = OverlayMonitor(
      id: 'primary',
      bounds: Rect.fromLTWH(0, 0, 1920, 1080),
      primary: true,
    );
    const secondary = OverlayMonitor(
      id: 'secondary',
      bounds: Rect.fromLTWH(-2560, 0, 2560, 1440),
    );
    const dual = OverlayDisplay(
      bounds: Rect.fromLTWH(-2560, 0, 4480, 1440),
      scale: 1.5,
      monitors: [secondary, primary],
    );
    const single = OverlayDisplay(
      bounds: Rect.fromLTWH(0, 0, 1920, 1080),
      scale: 1,
      monitors: [primary],
    );
    final host = _Host();
    addTearDown(host.value.dispose);
    host.value.set(host.state.copyWith(display: dual));
    final store = _Store();
    final model = OverlayViewModel(
      initialLayout: const OverlayLayout(
        monitorId: 'secondary',
        left: .25,
        top: .125,
        width: .5,
        height: .5,
      ),
      layoutStore: store,
      host: host,
      auth: _Auth(),
      chat: _Chat(),
    );
    addTearDown(model.dispose);
    host.value.set(host.state.copyWith(display: single));
    host.value.set(host.state.copyWith(interactive: true));
    host.value.set(host.state.copyWith(interactive: false));
    host.value.set(host.state.copyWith(display: dual));
    const original = Rect.fromLTWH(-1920, 180, 1280, 720);
    const fallback = Rect.fromLTWH(480, 135, 960, 540);
    expect(host.bounds, [original, fallback, fallback, original]);
    expect(model.frame.current.layout.monitorId, 'secondary');
    expect(store.saved, isNull);
  });

  test(
    'locking mid-gesture saves the latest position and ignores late deltas',
    () {
      const desktop = Size(1920, 1080);
      const display = OverlayDisplay(
        bounds: Rect.fromLTWH(0, 0, 1920, 1080),
        scale: 1,
        monitors: [
          OverlayMonitor(
            id: 'main',
            primary: true,
            bounds: Rect.fromLTWH(0, 0, 1920, 1080),
          ),
        ],
      );
      final host = _Host();
      addTearDown(host.value.dispose);
      host.value.set(host.state.copyWith(interactive: true, display: display));
      final store = _Store();
      final model = _model(host, store);
      addTearDown(model.dispose);
      model.move(const Offset(-100, 50), desktop);
      model.resize(ResizeHandle.right, const Offset(25, 0), desktop);
      expect(host.bounds, isEmpty);
      final moved = model.frame.current.layout;
      host.value.set(host.state.copyWith(interactive: false));
      expect(host.bounds, [const Rect.fromLTRB(1225, 136, 1787, 914)]);
      expect(store.saved, same(moved));
      model.move(const Offset(-50, 0), desktop);
      model.resize(ResizeHandle.right, const Offset(10, 0), desktop);
      expect(model.frame.current.layout, same(moved));
      expect(host.bounds, hasLength(1));
    },
  );

  test(
    'capture success publishes the updated layout with a completed process',
    () async {
      final host = _Host();
      final store = _Store();
      final viewModel = _model(host, store);
      addTearDown(viewModel.dispose);
      addTearDown(host.value.dispose);
      final events = <OverlayFrameState>[];
      final subscription = viewModel.frame.changes.listen(events.add);
      addTearDown(subscription.cancel);
      final changing = viewModel.changeCaptureExclusion(true);
      expect(events.single.captureExclusionProcess.isActive, isTrue);
      expect(events.single.layout.excludedFromCapture, isFalse);
      host.pending.complete();
      await changing;
      expect(events.last.layout.excludedFromCapture, isTrue);
      expect(events.last.captureExclusionProcess.isActive, isFalse);
      expect(
        events
            .where((state) => state.layout.excludedFromCapture)
            .every((state) => !state.captureExclusionProcess.isActive),
        isTrue,
      );
      expect(store.saved, same(events.last.layout));
    },
  );

  test(
    'capture initialization failure publishes rollback and feedback together',
    () async {
      final host = _Host(failInitialize: true);
      final viewModel = _model(host, _Store(), excluded: true);
      addTearDown(viewModel.dispose);
      addTearDown(host.value.dispose);
      final events = <OverlayFrameState>[];
      final subscription = viewModel.frame.changes.listen(events.add);
      addTearDown(subscription.cancel);
      await Future<void>.delayed(Duration.zero);
      expect(events, hasLength(1));
      expect(events.single.layout.excludedFromCapture, isFalse);
      expect(
        events.single.captureExclusionProcess.error,
        OverlayFailure.captureExclusion,
      );
    },
  );

  test(
    'chat listeners immediately see the new projected connection status',
    () async {
      final host = _Host();
      final chat = _Chat();
      final viewModel = _model(host, _Store(), chat: chat);
      addTearDown(viewModel.dispose);
      addTearDown(host.value.dispose);
      addTearDown(chat.value.dispose);
      final observed = <ChatConnectionStatus>[];
      final subscription = viewModel.chatState.changes.listen(
        (_) => observed.add(viewModel.connectionStatus.current),
      );
      addTearDown(subscription.cancel);
      chat.value.set(
        const ChatState(status: ChatConnectionStatus.connected, items: []),
      );
      expect(observed, [ChatConnectionStatus.connected]);
    },
  );

  test('chat and sign-in views read the services without copies', () {
    final host = _Host();
    final chat = _Chat();
    final viewModel = _model(host, _Store(), chat: chat);
    addTearDown(viewModel.dispose);
    addTearDown(host.value.dispose);
    addTearDown(chat.value.dispose);
    const next = ChatState(status: ChatConnectionStatus.connected, items: []);
    chat.value.set(next);
    expect(viewModel.chatState.current, same(next));
    expect(viewModel.chatState, same(viewModel.chatState));
    expect(viewModel.signedIn.current, isFalse);
  });
}

OverlayViewModel _model(
  _Host host,
  _Store store, {
  bool excluded = false,
  _Chat? chat,
}) => OverlayViewModel(
  initialLayout: const OverlayLayout.defaults().withExcludedFromCapture(
    excluded,
  ),
  layoutStore: store,
  host: host,
  auth: _Auth(),
  chat: chat ?? _Chat(),
);

class _Host extends Fake implements OverlayHost {
  _Host({this.failInitialize = false});
  final bool failInitialize;
  final pending = Completer<void>();
  final bounds = <Rect?>[];
  @override
  Future<void> setChatBounds(Rect? value) async => bounds.add(value);
  final value = ObservableValue<OverlayHostState>(
    current: const OverlayHostState.initial(),
  );
  @override
  OverlayHostState get state => value.current;
  @override
  Stream<OverlayHostState> get states => value.changes;
  @override
  Future<void> initialize({bool excludedFromCapture = false}) async {
    if (failInitialize) throw PlatformException(code: 'capture');
  }

  @override
  Future<void> setExcludedFromCapture(bool excluded) async {
    await pending.future;
    value.set(state.copyWith(excludedFromCapture: excluded));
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
  final value = ObservableValue<ChatState>(current: const ChatState.idle());
  @override
  ChatState get state => value.current;
  @override
  Stream<ChatState> get states => value.changes;
  @override
  void setNewChatterNotifications(bool enabled) {}

  @override
  void setNewFollowerNotifications(bool enabled) {}

  @override
  void setEmoteOptions(ThirdPartyEmoteOptions options) {}
  @override
  Future<void> leave() async => value.dispose();
}

class _Store extends Fake implements OverlayLayoutStore {
  OverlayLayout? saved;
  @override
  Future<void> save(OverlayLayout layout) async => saved = layout;
}
