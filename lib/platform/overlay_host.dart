import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:observable_state/observable_state.dart';
import 'package:twitch_chat_overlay/platform/overlay_display.dart';

final class OverlayHostState {
  const OverlayHostState({
    required this.topmost,
    required this.interactive,
    this.excludedFromCapture = false,
    this.display,
  });

  const OverlayHostState.initial()
    : topmost = true,
      interactive = false,
      display = null,
      excludedFromCapture = false;

  final bool topmost;
  final bool interactive;
  final bool excludedFromCapture;
  final OverlayDisplay? display;

  OverlayHostState copyWith({
    bool? topmost,
    bool? interactive,
    bool? excludedFromCapture,
    OverlayDisplay? display,
  }) {
    return OverlayHostState(
      topmost: topmost ?? this.topmost,
      interactive: interactive ?? this.interactive,
      excludedFromCapture: excludedFromCapture ?? this.excludedFromCapture,
      display: display ?? this.display,
    );
  }
}

abstract interface class OverlayHost {
  OverlayHostState get state;
  Stream<OverlayHostState> get states;
  Stream<void> get closeRequests;

  Future<void> initialize({bool excludedFromCapture = false});
  Future<void> setVisible(bool visible);
  Future<void> setInteractive(bool interactive);

  /// Absolute physical screen pixels, or the desktop if no display is available.
  Future<void> setChatBounds(Rect? bounds);

  Future<void> setTopmost(bool topmost);
  Future<void> setExcludedFromCapture(bool excluded);
  Future<void> openUpdater(String locale);
  Future<void> close();
}

final class MethodChannelOverlayHost implements OverlayHost {
  static const MethodChannel _channel = MethodChannel('overlay/window');

  final StreamController<void> _closeRequests =
      StreamController<void>.broadcast(sync: true);

  final ObservableValue<OverlayHostState> _observable = ObservableValue(
    current: const OverlayHostState.initial(),
  );

  OverlayHostState get _state => _observable.current;
  Future<void>? _initialization;
  int _interactionRevision = 0;

  @override
  OverlayHostState get state => _state;

  @override
  Stream<OverlayHostState> get states => _observable.changes;

  @override
  Stream<void> get closeRequests => _closeRequests.stream;

  @override
  Future<void> initialize({bool excludedFromCapture = false}) =>
      _initialization ??= _initialize(excludedFromCapture);

  Future<void> _initialize(bool excludedFromCapture) async {
    _channel.setMethodCallHandler(_handleNativeCall);
    final rawState = await _channel.invokeMapMethod<String, Object?>(
      'getState',
    );
    _emit(
      OverlayHostState(
        topmost: rawState?['topmost'] as bool? ?? true,
        interactive: rawState?['interactive'] as bool? ?? false,
        excludedFromCapture: rawState?['excludedFromCapture'] as bool? ?? false,
        display: OverlayDisplay.fromNative(rawState?['display']),
      ),
    );
    if (_state.excludedFromCapture != excludedFromCapture) {
      await setExcludedFromCapture(excludedFromCapture);
    }
  }

  @override
  Future<void> setVisible(bool visible) =>
      _channel.invokeMethod<void>('setVisible', visible);

  @override
  Future<void> setInteractive(bool interactive) async {
    final revision = ++_interactionRevision;
    await _channel.invokeMethod<void>('setInteractive', interactive);
    // A hotkey may have been handled on either side of our native resize.
    // Only in that case, reconcile with the mode that actually won on Win32.
    if (revision != _interactionRevision) {
      final latest = _interactionRevision;
      final state = await _channel.invokeMapMethod<String, Object?>('getState');
      if (latest != _interactionRevision) return;
      interactive = state?['interactive'] as bool? ?? _state.interactive;
    }
    _emit(_state.copyWith(interactive: interactive));
  }

  @override
  Future<void> setChatBounds(Rect? bounds) async {
    try {
      final shrank = await _channel.invokeMethod<bool>(
        'setChatBounds',
        bounds == null
            ? null
            : <String, int>{
                'left': bounds.left.toInt(),
                'top': bounds.top.toInt(),
                'width': bounds.width.toInt(),
                'height': bounds.height.toInt(),
              },
      );
      if (shrank == true) unawaited(_finishResize(_interactionRevision));
    } on PlatformException catch (error) {
      if (error.code != 'PLACEMENT_FAILED') rethrow;
      // Win32 already tried the desktop fallback. Keep the current window
      // usable and retry on the next lock or display change.
      debugPrint('Could not position the chat window: $error');
    }
  }

  // With a static chat the Windows renderer can retain desktop-sized buffers
  // until several more frames have been presented. Allow a short, bounded
  // sequence of compact frames without scheduling a continuous animation.
  Future<void> _finishResize(int revision) async {
    final scheduler = SchedulerBinding.instance;
    for (var i = 0; i < 12; i++) {
      if (_state.interactive ||
          revision != _interactionRevision ||
          !scheduler.framesEnabled) {
        return;
      }
      await scheduler.endOfFrame;
    }
  }

  @override
  Future<void> setTopmost(bool topmost) async {
    await _channel.invokeMethod<void>('setTopmost', topmost);
    _emit(_state.copyWith(topmost: topmost));
  }

  @override
  Future<void> setExcludedFromCapture(bool excluded) async {
    await _channel.invokeMethod<void>('setExcludedFromCapture', excluded);
    _emit(_state.copyWith(excludedFromCapture: excluded));
  }

  @override
  Future<void> openUpdater(String locale) async {
    await setInteractive(false);
    await _channel.invokeMethod<void>('openUpdater', locale);
  }

  @override
  Future<void> close() => _channel.invokeMethod<void>('close');

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method == 'closeRequested') {
      _closeRequests.add(null);
    } else if (call.method == 'interactionChanged') {
      _interactionRevision++;
      _emit(_state.copyWith(interactive: call.arguments as bool));
    } else if (call.method == 'displayChanged') {
      final display = OverlayDisplay.fromNative(call.arguments);
      if (display != null) _emit(_state.copyWith(display: display));
    }
  }

  void _emit(OverlayHostState value) {
    _observable.set(value);
  }
}
