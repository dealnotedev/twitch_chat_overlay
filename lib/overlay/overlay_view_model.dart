import 'dart:async';

import 'package:flutter/services.dart';
import 'package:observable_state/observable_state.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout_store.dart';
import 'package:twitch_chat_overlay/platform/overlay_host.dart';
import 'package:twitch_chat_overlay/twitch/twitch_auth.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_session.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chatters.dart';

enum OverlayFailure { captureExclusion }

final class OverlayFrameState {
  const OverlayFrameState({
    required this.layout,
    required this.host,
    this.settingsOpen = false,
    this.captureExclusionProcess = const SimpleFailableProcess.initial(),
  });

  final OverlayLayout layout;
  final OverlayHostState host;
  final bool settingsOpen;
  final SimpleFailableProcess captureExclusionProcess;

  OverlayFrameState copyWith({
    OverlayLayout? layout,
    OverlayHostState? host,
    bool? settingsOpen,
    SimpleFailableProcess? captureExclusionProcess,
  }) => OverlayFrameState(
    layout: layout ?? this.layout,
    host: host ?? this.host,
    settingsOpen: settingsOpen ?? this.settingsOpen,
    captureExclusionProcess:
        captureExclusionProcess ?? this.captureExclusionProcess,
  );
}

final class OverlayViewModel extends BaseViewModel {
  OverlayViewModel({
    required OverlayLayout initialLayout,
    required this._layoutStore,
    required OverlayHost host,
    required this._auth,
    required this._chat,
  }) : _host = host {
    _chat.setEmoteOptions(initialLayout.emoteOptions);
    _chat.setNewChatterNotifications(initialLayout.newChatterNotifications);
    _frame = register(
      ObservableValue(
        current: OverlayFrameState(
          layout: host.state.display == null
              ? initialLayout
              : initialLayout.anchorToDisplay(host.state.display!),
          host: host.state,
        ),
      ),
    );
    observe(_host.states, (hostState) {
      final needsAnchor =
          _frame.current.layout.monitorId == null && hostState.display != null;
      // The hotkey can remove a drag handle before its onPanEnd is delivered.
      if (!hostState.interactive &&
          (_layoutDirty || _frame.current.settingsOpen)) {
        unawaited(saveLayout());
      }
      _frame.set(
        _frame.current.copyWith(
          host: hostState,
          layout: hostState.display == null
              ? _frame.current.layout
              : _frame.current.layout.anchorToDisplay(hostState.display!),
          settingsOpen: hostState.interactive && _frame.current.settingsOpen,
        ),
      );
      _placeLockedChat();
      if (needsAnchor) {
        unawaited(saveLayout());
      }
    });
    _placeLockedChat();
    observe(_auth.states, _onAuthState);
    unawaited(_initializeHost());
    unawaited(_auth.initialize());
    if (initialLayout.monitorId == null && host.state.display != null) {
      unawaited(saveLayout());
    }
  }

  late final ObservableValue<OverlayFrameState> _frame;
  // Views over the services' own state: no copies to keep in sync.
  late final Observable<TwitchAuthState> authState = Observable.of(
    () => _auth.state,
    _auth.states,
  );
  late final Observable<ChatState> chatState = Observable.of(
    () => _chat.state,
    _chat.states,
  );
  late final Observable<bool> signedIn = authState.select(
    (state) => state.status == TwitchAuthStatus.signedIn,
  );
  late final Observable<NewChatterIssue?> newChatterIssue = chatState.select(
    (state) => state.newChatterIssue,
  );
  // The settings panel is also reachable before connecting or while offline.
  late final Observable<bool> hasFollowerAccess = authState.select(
    (state) => state.token?.scopes.contains(followerScope) ?? false,
  );
  late final Observable<FollowIssue?> followIssue = chatState.select(
    (state) => state.followIssue,
  );
  late final Observable<ChatConnectionStatus> connectionStatus = chatState
      .select((state) => state.status);

  Observable<OverlayFrameState> get frame => _frame;
  final OverlayLayoutStore _layoutStore;
  final OverlayHost _host;
  final TwitchAuth _auth;
  final TwitchChatSession _chat;
  bool _layoutDirty = false;

  void _placeLockedChat() {
    final current = _frame.current;
    final display = current.host.display;
    if (current.host.interactive || display == null) return;
    // Resolve against the full desktop, even when the current view is tiny.
    // On lock this also includes drag updates not yet persisted to disk.
    unawaited(_host.setChatBounds(current.layout.resolvePhysical(display)));
  }

  Future<void> _initializeHost() async {
    try {
      await _host.initialize(
        excludedFromCapture: _frame.current.layout.excludedFromCapture,
      );
    } on PlatformException catch (error, stack) {
      if (isDisposed) return;
      _frame.set(
        _frame.current.copyWith(
          layout: _frame.current.layout.withExcludedFromCapture(
            _host.state.excludedFromCapture,
          ),
          captureExclusionProcess: SimpleFailableProcess.failed(
            OverlayFailure.captureExclusion,
            cause: error,
            stackTrace: stack,
          ),
        ),
      );
    }
  }

  Future<void> openSettings() async {
    if (isDisposed) return;
    await _host.setInteractive(true);
    if (!isDisposed && _host.state.interactive) {
      _frame.set(_frame.current.copyWith(settingsOpen: true));
    }
  }

  void toggleSettings() {
    if (isDisposed) return;
    if (_frame.current.settingsOpen) {
      closeSettings();
    } else {
      _frame.set(_frame.current.copyWith(settingsOpen: true));
    }
  }

  void closeSettings() {
    if (isDisposed || !_frame.current.settingsOpen) return;
    unawaited(saveLayout());
    _frame.set(_frame.current.copyWith(settingsOpen: false));
  }

  void updateLayout(OverlayLayout layout) {
    if (isDisposed) return;
    final previous = _frame.current.layout;
    _layoutDirty = true;
    _frame.set(_frame.current.copyWith(layout: layout));
    if (!isDisposed) _chat.setEmoteOptions(layout.emoteOptions);
    if (!isDisposed &&
        layout.newChatterNotifications != previous.newChatterNotifications) {
      _chat.setNewChatterNotifications(layout.newChatterNotifications);
    }
    if (!isDisposed &&
        layout.newFollowerNotifications &&
        !previous.newFollowerNotifications &&
        _chat.state.followIssue == FollowIssue.unavailable) {
      _chat.retryFollowSubscription();
    }
  }

  void move(Offset delta, Size viewport) {
    final frame = _frame.current;
    if (!frame.host.interactive) return;
    updateLayout(
      frame.layout.moveBy(delta, viewport, display: frame.host.display),
    );
  }

  void resize(ResizeHandle handle, Offset delta, Size viewport) {
    final frame = _frame.current;
    if (!frame.host.interactive) return;
    updateLayout(
      frame.layout.resizeBy(
        handle,
        delta,
        viewport,
        display: frame.host.display,
      ),
    );
  }

  Future<void> saveLayout() {
    _layoutDirty = false;
    return _layoutStore.save(_frame.current.layout);
  }

  Future<void> changeCaptureExclusion(bool excluded) async {
    if (isDisposed || _frame.current.captureExclusionProcess.isActive) return;
    _frame.set(
      _frame.current.copyWith(
        captureExclusionProcess: const SimpleFailableProcess.loading(),
      ),
    );
    if (isDisposed) return;
    try {
      await _host.setExcludedFromCapture(excluded);
    } catch (error, stack) {
      if (!isDisposed) {
        _frame.set(
          _frame.current.copyWith(
            captureExclusionProcess: SimpleFailableProcess.failed(
              OverlayFailure.captureExclusion,
              cause: error,
              stackTrace: stack,
            ),
          ),
        );
      }
      return;
    }
    if (isDisposed) return;
    _frame.set(
      _frame.current.copyWith(
        layout: _frame.current.layout.withExcludedFromCapture(excluded),
        captureExclusionProcess: const SimpleFailableProcess.initial(),
      ),
    );
    if (isDisposed) return;
    await saveLayout();
  }

  Future<void> lock() => _host.setInteractive(false);

  Future<void> signIn() async {
    if (isDisposed) return;
    await _host.setInteractive(false);
    if (!isDisposed) await _auth.signIn();
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> openVerificationPage() => _auth.openVerificationPage();

  Future<void> cancelSignIn() => _auth.cancelSignIn();

  void _onAuthState(TwitchAuthState value) {
    final token = value.token;
    if (value.status == TwitchAuthStatus.signedIn && token != null) {
      unawaited(_chat.join(broadcasterId: token.userId));
    } else if (value.status == TwitchAuthStatus.signedOut ||
        value.status == TwitchAuthStatus.failure) {
      unawaited(_chat.leave());
    }
  }

  @override
  void dispose() {
    if (isDisposed) return;
    super.dispose();
    unawaited(_chat.leave());
  }
}
