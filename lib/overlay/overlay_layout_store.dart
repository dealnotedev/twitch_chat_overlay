import 'package:shared_preferences/shared_preferences.dart';
import 'package:twitch_chat_overlay/chat/notification_settings.dart';
import 'package:twitch_chat_overlay/emotes/emote_options.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout.dart';

abstract interface class OverlayLayoutStore {
  Future<OverlayLayout> load();
  Future<void> save(OverlayLayout layout);
}

final class SharedPreferencesOverlayLayoutStore implements OverlayLayoutStore {
  static const String _captureExclusionKey = 'overlay.capture.excluded';
  static const String _sevenTvKey = 'overlay.integrations.sevenTv';
  static const String _betterTtvKey = 'overlay.integrations.betterTtv';
  static const String _leftKey = 'overlay.layout.left';
  static const String _monitorKey = 'overlay.layout.monitor';
  static const String _topKey = 'overlay.layout.top';
  static const String _widthKey = 'overlay.layout.width';
  static const String _heightKey = 'overlay.layout.height';
  static const String _contentOpacityKey = 'overlay.content.opacity';
  static const String _opacityKey = 'overlay.background.opacity';
  static const String _gifCountKey = 'overlay.gif.playCount';
  static const String _fontWeightKey = 'overlay.messages.fontWeight';
  static const String _fontSizeKey = 'overlay.messages.fontSize';
  static const String _lifetimeKey = 'overlay.messages.lifetimeMinutes';
  static const String _viewerCountKey = 'overlay.components.viewerCount';
  static const String _newChatterKey = 'overlay.notifications.newChatters';
  static const String _raidsKey = 'overlay.notifications.raids';
  static const String _subscriptionsKey = 'overlay.notifications.subscriptions';
  static const String _channelPointsKey =
      'overlay.notifications.channelPointsRewards';
  static const String _powerUpsKey = 'overlay.notifications.powerUps';
  static const String _newFollowerKey = 'overlay.notifications.newFollowers';
  static const String _connectionIndicatorKey =
      'overlay.components.connectionIndicator';

  @override
  Future<OverlayLayout> load() async {
    final preferences = await SharedPreferences.getInstance();
    final excludedFromCapture =
        preferences.getBool(_captureExclusionKey) ?? false;
    final emoteOptions = ThirdPartyEmoteOptions(
      sevenTv: preferences.getBool(_sevenTvKey) ?? false,
      betterTtv: preferences.getBool(_betterTtvKey) ?? false,
    );
    final showViewerCount = preferences.getBool(_viewerCountKey) ?? true;
    final notificationSettings = const ChatNotificationSettings().copyWith(
      newChatters: preferences.getBool(_newChatterKey),
      raids: preferences.getBool(_raidsKey),
      subscriptions: preferences.getBool(_subscriptionsKey),
      channelPointsRewards: preferences.getBool(_channelPointsKey),
      powerUps: preferences.getBool(_powerUpsKey),
      newFollowers: preferences.getBool(_newFollowerKey),
    );
    final showConnectionIndicator =
        preferences.getBool(_connectionIndicatorKey) ?? true;
    final fontWeight =
        preferences.getInt(_fontWeightKey) ??
        const OverlayLayout.defaults().chatFontWeight;
    final fontSize =
        preferences.getDouble(_fontSizeKey) ??
        const OverlayLayout.defaults().chatFontSize;
    final left = preferences.getDouble(_leftKey);
    final top = preferences.getDouble(_topKey);
    final width = preferences.getDouble(_widthKey);
    final height = preferences.getDouble(_heightKey);
    final gifPlayCount =
        preferences.getInt(_gifCountKey) ??
        const OverlayLayout.defaults().gifPlayCount;
    final contentOpacity =
        preferences.getDouble(_contentOpacityKey) ??
        OverlayLayout.defaultContentOpacity;
    final storedOpacity = preferences.getDouble(_opacityKey);
    final lifetime =
        preferences.getInt(_lifetimeKey) ??
        const OverlayLayout.defaults().messageLifetimeMinutes;
    final opacity = storedOpacity != null && storedOpacity.isFinite
        ? storedOpacity.clamp(0.0, 1.0)
        : OverlayLayout.defaultBackgroundOpacity;

    final layout =
        left == null || top == null || width == null || height == null
        ? const OverlayLayout.defaults()
        : OverlayLayout(
            monitorId: preferences.getString(_monitorKey),
            left: left,
            top: top,
            width: width,
            height: height,
          );
    return layout
        .withExcludedFromCapture(excludedFromCapture)
        .withEmoteOptions(emoteOptions)
        .withNotificationSettings(notificationSettings)
        .withVisibleComponents(
          showViewerCount: showViewerCount,
          showConnectionIndicator: showConnectionIndicator,
        )
        .withBackgroundOpacity(opacity)
        .withChatFontWeight(fontWeight)
        .withChatFontSize(fontSize)
        .withContentOpacity(contentOpacity)
        .withMessageLifetimeMinutes(lifetime)
        .withGifPlayCount(gifPlayCount);
  }

  @override
  Future<void> save(OverlayLayout layout) async {
    final preferences = await SharedPreferences.getInstance();
    final notifications = layout.notificationSettings;
    await Future.wait<void>([
      preferences.setBool(_captureExclusionKey, layout.excludedFromCapture),
      preferences.setBool(_sevenTvKey, layout.emoteOptions.sevenTv),
      preferences.setBool(_betterTtvKey, layout.emoteOptions.betterTtv),
      preferences.setBool(_viewerCountKey, layout.showViewerCount),
      preferences.setBool(_newChatterKey, notifications.newChatters),
      preferences.setBool(_raidsKey, notifications.raids),
      preferences.setBool(_subscriptionsKey, notifications.subscriptions),
      preferences.setBool(
        _channelPointsKey,
        notifications.channelPointsRewards,
      ),
      preferences.setBool(_powerUpsKey, notifications.powerUps),
      preferences.setBool(_newFollowerKey, notifications.newFollowers),
      preferences.setBool(
        _connectionIndicatorKey,
        layout.showConnectionIndicator,
      ),
      preferences.setDouble(_leftKey, layout.left),
      if (layout.monitorId case final monitorId?)
        preferences.setString(_monitorKey, monitorId)
      else
        preferences.remove(_monitorKey),
      preferences.setDouble(_topKey, layout.top),
      preferences.setDouble(_widthKey, layout.width),
      preferences.setDouble(_heightKey, layout.height),
      preferences.setDouble(_opacityKey, layout.backgroundOpacity),
      preferences.setDouble(_contentOpacityKey, layout.contentOpacity),
      preferences.setInt(_lifetimeKey, layout.messageLifetimeMinutes),
      preferences.setInt(_gifCountKey, layout.gifPlayCount),
      preferences.setDouble(_fontSizeKey, layout.chatFontSize),
      preferences.setInt(_fontWeightKey, layout.chatFontWeight),
    ]);
  }
}
