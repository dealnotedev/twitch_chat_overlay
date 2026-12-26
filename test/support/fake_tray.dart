import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Emulates the Windows side, including the standard codec in both directions.
class FakeTray {
  FakeTray() {
    _messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      await onCall?.call(call);
      return null;
    });
    addTearDown(() => _messenger.setMockMethodCallHandler(_channel, null));
  }

  static const _channel = MethodChannel('overlay/tray');
  final _messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  Future<void> Function(MethodCall call)? onCall;

  Iterable<String> get methods => calls.map((call) => call.method);
  Map<String, String> get labels =>
      (calls.last.arguments as Map).cast<String, String>();

  Future<bool> action(String action) => send(MethodCall('trayAction', action));

  Future<bool> send(MethodCall call) async {
    final reply = await _messenger.handlePlatformMessage(
      _channel.name,
      _channel.codec.encodeMethodCall(call),
      null,
    );
    if (reply == null) return false;
    _channel.codec.decodeEnvelope(reply);
    return true;
  }
}
