import 'dart:ui';

import 'package:twitch_chat_overlay/chat/chat_font_size.dart';
import 'package:twitch_chat_overlay/chat/chat_font_weight.dart';
import 'package:twitch_chat_overlay/chat/chat_message_retention.dart';
import 'package:twitch_chat_overlay/chat/gif_playback.dart';
import 'package:twitch_chat_overlay/chat/notification_settings.dart';
import 'package:twitch_chat_overlay/emotes/emote_options.dart';
import 'package:twitch_chat_overlay/platform/overlay_display.dart';

enum ResizeHandle {
  topLeft,
  top,
  topRight,
  right,
  bottomRight,
  bottom,
  bottomLeft,
  left,
}

/// Fractions of the selected monitor, or of the host for legacy layouts.
final class OverlayLayout {
  const OverlayLayout({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    this.monitorId,
    this.backgroundOpacity = defaultBackgroundOpacity,
    this.contentOpacity = defaultContentOpacity,
    this.messageLifetimeMinutes = ChatMessageRetention.defaultMinutes,
    this.gifPlayCount = GifPlayback.defaultCount,
    this.chatFontSize = ChatFontSize.defaultSize,
    this.chatFontWeight = ChatFontWeight.defaultWeight,
    this.showViewerCount = true,
    this.showConnectionIndicator = true,
    this.notificationSettings = const ChatNotificationSettings(),
    this.excludedFromCapture = false,
    this.emoteOptions = const ThirdPartyEmoteOptions(),
  });

  const OverlayLayout.defaults()
    : this(left: 0.69, top: 0.08, width: 0.28, height: 0.72);

  static const double defaultContentOpacity = 1.0;
  static const double defaultBackgroundOpacity = 0.85;
  static const double minimumWidth = 320;
  static const double minimumHeight = 220;

  final double left;
  final double top;
  final double width;
  final double height;
  final String? monitorId;
  final double backgroundOpacity;
  final double contentOpacity;
  final int messageLifetimeMinutes;
  final int gifPlayCount;
  final double chatFontSize;
  final int chatFontWeight;
  final bool showViewerCount;
  final bool showConnectionIndicator;
  final ChatNotificationSettings notificationSettings;
  final bool excludedFromCapture;
  final ThirdPartyEmoteOptions emoteOptions;

  bool get newChatterNotifications => notificationSettings.newChatters;
  bool get newFollowerNotifications => notificationSettings.newFollowers;

  OverlayLayout _copyWith({
    String? monitorId,
    double? left,
    double? top,
    double? width,
    double? height,
    double? backgroundOpacity,
    double? contentOpacity,
    int? messageLifetimeMinutes,
    int? gifPlayCount,
    double? chatFontSize,
    int? chatFontWeight,
    bool? showViewerCount,
    bool? showConnectionIndicator,
    ChatNotificationSettings? notificationSettings,
    bool? excludedFromCapture,
    ThirdPartyEmoteOptions? emoteOptions,
  }) => OverlayLayout(
    monitorId: monitorId ?? this.monitorId,
    left: left ?? this.left,
    top: top ?? this.top,
    width: width ?? this.width,
    height: height ?? this.height,
    backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
    contentOpacity: contentOpacity ?? this.contentOpacity,
    messageLifetimeMinutes:
        messageLifetimeMinutes ?? this.messageLifetimeMinutes,
    gifPlayCount: gifPlayCount ?? this.gifPlayCount,
    chatFontSize: chatFontSize ?? this.chatFontSize,
    chatFontWeight: chatFontWeight ?? this.chatFontWeight,
    showViewerCount: showViewerCount ?? this.showViewerCount,
    showConnectionIndicator:
        showConnectionIndicator ?? this.showConnectionIndicator,
    notificationSettings: notificationSettings ?? this.notificationSettings,
    excludedFromCapture: excludedFromCapture ?? this.excludedFromCapture,
    emoteOptions: emoteOptions ?? this.emoteOptions,
  );

  OverlayLayout withNewChatterNotifications(bool value) =>
      withNotificationSettings(
        notificationSettings.copyWith(newChatters: value),
      );

  OverlayLayout withNotificationSettings(ChatNotificationSettings value) =>
      _copyWith(notificationSettings: value);

  OverlayLayout withNewFollowerNotifications(bool value) =>
      withNotificationSettings(
        notificationSettings.copyWith(newFollowers: value),
      );

  OverlayLayout withEmoteOptions(ThirdPartyEmoteOptions value) =>
      _copyWith(emoteOptions: value);

  OverlayLayout withExcludedFromCapture(bool value) =>
      _copyWith(excludedFromCapture: value);

  OverlayLayout withVisibleComponents({
    bool? showViewerCount,
    bool? showConnectionIndicator,
  }) => _copyWith(
    showViewerCount: showViewerCount,
    showConnectionIndicator: showConnectionIndicator,
  );

  OverlayLayout withChatFontWeight(int value) =>
      _copyWith(chatFontWeight: ChatFontWeight.normalize(value));

  OverlayLayout withChatFontSize(double value) =>
      _copyWith(chatFontSize: ChatFontSize.normalize(value));

  OverlayLayout withMessageLifetimeMinutes(int value) => _copyWith(
    messageLifetimeMinutes: value.clamp(
      ChatMessageRetention.minimumMinutes,
      ChatMessageRetention.maximumMinutes,
    ),
  );

  OverlayLayout withBackgroundOpacity(double value) =>
      _copyWith(backgroundOpacity: value.clamp(0.0, 1.0));

  OverlayLayout withContentOpacity(double value) => _copyWith(
    contentOpacity: value.isFinite
        ? value.clamp(0.0, 1.0)
        : defaultContentOpacity,
  );

  OverlayLayout withGifPlayCount(int value) => _copyWith(
    gifPlayCount: value.clamp(
      GifPlayback.unlimitedCount,
      GifPlayback.maximumCount,
    ),
  );

  Rect resolve(Size viewport, {OverlayDisplay? display}) {
    if (viewport.isEmpty) return Rect.zero;
    final monitor = monitorId != null && display != null
        ? display.logicalBounds(display.monitorForId(monitorId!))
        : Offset.zero & viewport;
    return _clamp(
      Rect.fromLTWH(
        monitor.left + left * monitor.width,
        monitor.top + top * monitor.height,
        width * monitor.width,
        height * monitor.height,
      ),
      viewport,
    );
  }

  /// Window bounds in absolute Win32 pixels, independent of the current client size.
  Rect resolvePhysical(OverlayDisplay display) {
    final rect = resolve(display.logicalSize, display: display);
    final desktop = display.bounds;
    double x(double value) =>
        (desktop.left + value * display.scale).roundToDouble();
    double y(double value) =>
        (desktop.top + value * display.scale).roundToDouble();

    // Snap both edges independently so rounding the origin cannot shift the far edge.
    final left = clampDouble(x(rect.left), desktop.left, desktop.right - 1);
    final top = clampDouble(y(rect.top), desktop.top, desktop.bottom - 1);
    return Rect.fromLTRB(
      left,
      top,
      clampDouble(x(rect.right), left + 1, desktop.right),
      clampDouble(y(rect.bottom), top + 1, desktop.bottom),
    );
  }

  // Adopt the current placement once for settings saved before monitor anchoring.
  OverlayLayout anchorToDisplay(OverlayDisplay display) => monitorId != null
      ? this
      : _fromRect(resolve(display.logicalSize), display.logicalSize, display);

  OverlayLayout moveBy(Offset delta, Size viewport, {OverlayDisplay? display}) {
    return _fromRect(
      resolve(viewport, display: display).shift(delta),
      viewport,
      display,
    );
  }

  OverlayLayout resizeBy(
    ResizeHandle handle,
    Offset delta,
    Size viewport, {
    OverlayDisplay? display,
  }) {
    final current = resolve(viewport, display: display);
    var left = current.left;
    var top = current.top;
    var right = current.right;
    var bottom = current.bottom;

    switch (handle) {
      case ResizeHandle.topLeft:
        left += delta.dx;
        top += delta.dy;
        break;
      case ResizeHandle.top:
        top += delta.dy;
        break;
      case ResizeHandle.topRight:
        right += delta.dx;
        top += delta.dy;
        break;
      case ResizeHandle.right:
        right += delta.dx;
        break;
      case ResizeHandle.bottomRight:
        right += delta.dx;
        bottom += delta.dy;
        break;
      case ResizeHandle.bottom:
        bottom += delta.dy;
        break;
      case ResizeHandle.bottomLeft:
        left += delta.dx;
        bottom += delta.dy;
        break;
      case ResizeHandle.left:
        left += delta.dx;
        break;
    }

    if (right - left < minimumWidth) {
      if (_movesLeft(handle)) {
        left = right - minimumWidth;
      } else {
        right = left + minimumWidth;
      }
    }
    if (bottom - top < minimumHeight) {
      if (_movesTop(handle)) {
        top = bottom - minimumHeight;
      } else {
        bottom = top + minimumHeight;
      }
    }

    return _fromRect(
      Rect.fromLTRB(left, top, right, bottom),
      viewport,
      display,
    );
  }

  OverlayLayout _fromRect(Rect rect, Size viewport, OverlayDisplay? display) {
    if (viewport.isEmpty) return this;
    final clamped = _clamp(rect, viewport);
    final monitor = display?.monitorForRect(clamped);
    final reference = monitor != null
        ? display!.logicalBounds(monitor)
        : Offset.zero & viewport;
    return _copyWith(
      monitorId: monitor?.id,
      left: (clamped.left - reference.left) / reference.width,
      top: (clamped.top - reference.top) / reference.height,
      width: clamped.width / reference.width,
      height: clamped.height / reference.height,
    );
  }

  static Rect _clamp(Rect rect, Size viewport) {
    final minWidth = minimumWidth.clamp(0, viewport.width).toDouble();
    final minHeight = minimumHeight.clamp(0, viewport.height).toDouble();
    final width = rect.width.clamp(minWidth, viewport.width).toDouble();
    final height = rect.height.clamp(minHeight, viewport.height).toDouble();
    final left = rect.left.clamp(0, viewport.width - width).toDouble();
    final top = rect.top.clamp(0, viewport.height - height).toDouble();
    return Rect.fromLTWH(left, top, width, height);
  }

  static bool _movesLeft(ResizeHandle handle) {
    return switch (handle) {
      ResizeHandle.topLeft ||
      ResizeHandle.left ||
      ResizeHandle.bottomLeft => true,
      _ => false,
    };
  }

  static bool _movesTop(ResizeHandle handle) {
    return switch (handle) {
      ResizeHandle.topLeft || ResizeHandle.top || ResizeHandle.topRight => true,
      _ => false,
    };
  }
}
