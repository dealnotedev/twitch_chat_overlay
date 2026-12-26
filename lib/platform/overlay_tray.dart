import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/platform/overlay_host.dart';

/// Windows owns the tray icon and chooses Show or Hide when opening the menu.
final class OverlayTray {
  OverlayTray({required this.host, required this.beforeExit, this.onConfigure});

  static const _channel = MethodChannel('overlay/tray');
  final OverlayHost host;
  final Future<void> Function() beforeExit;
  final Future<void> Function()? onConfigure;
  Future<void>? _initialization;
  Future<void>? _disposal;
  StreamSubscription<void>? _closeSubscription;
  late String _locale;
  bool _exiting = false;

  bool get _stopped => _exiting || _disposal != null;

  Future<void> initialize(AppLocalizations strings) {
    if (_stopped) return Future.value();
    return _initialization ??= _initialize(strings);
  }

  Future<void> _initialize(AppLocalizations strings) async {
    _closeSubscription = host.closeRequests.listen((_) => _requestExit());
    _channel.setMethodCallHandler(_handleNativeCall);
    try {
      await _setTray(strings);
    } catch (_) {
      // A failed registration can still leave native resources behind.
      await dispose().catchError(_reportError);
      rethrow;
    }
  }

  Future<void> updateLocalizations(AppLocalizations strings) async {
    if (_stopped) return;
    if (_initialization == null) return initialize(strings);
    await _initialization;
    if (_stopped || _locale == strings.localeName) return;
    final previous = _locale;
    try {
      await _setTray(strings);
    } catch (_) {
      // Permit a retry without replacing a newer language selection.
      if (_locale == strings.localeName) _locale = previous;
      rethrow;
    }
  }

  Future<void> _setTray(AppLocalizations strings) {
    _locale = strings.localeName;
    return _channel.invokeMethod<void>('setTray', <String, String>{
      'tooltip': strings.appTitle,
      'hide': strings.trayHide,
      'show': strings.trayShow,
      'configure': strings.trayConfigure,
      'update': strings.trayUpdate,
      'exit': strings.exitApp,
    });
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method != 'trayAction' || _stopped) return;
    try {
      switch (call.arguments) {
        case 'show':
          await host.setVisible(true);
        case 'hide':
          await host.setVisible(false);
        case 'configure':
          await (onConfigure?.call() ?? host.setInteractive(true));
        case 'update':
          await host.openUpdater(_locale);
        case 'exit':
          _requestExit();
      }
    } catch (error, stack) {
      _reportError(error, stack);
    }
  }

  Future<void> dispose() => _disposal ??= _destroy();

  Future<void> _destroy() async {
    final subscription = _closeSubscription;
    if (subscription == null) return;
    _channel.setMethodCallHandler(null);
    // MethodChannel delivers in FIFO order, including during a pending setTray.
    await Future.wait([
      subscription.cancel(),
      _channel.invokeMethod<void>('disposeTray'),
    ]);
  }

  void _requestExit() {
    if (_stopped) return;
    _exiting = true;
    unawaited(_exit().catchError(_reportError));
  }

  Future<void> _exit() async {
    try {
      await beforeExit();
    } finally {
      try {
        await dispose();
      } finally {
        await host.close();
      }
    }
  }

  static void _reportError(Object error, StackTrace stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'overlay tray',
      ),
    );
  }
}
