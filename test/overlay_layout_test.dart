import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twitch_chat_overlay/chat/notification_settings.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout_store.dart';
import 'package:twitch_chat_overlay/emotes/emote_options.dart';

void main() {
  const viewport = Size(1920, 1080);

  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'notification defaults and saved preferences work with or without geometry',
    () async {
      final store = SharedPreferencesOverlayLayoutStore();
      for (final values in [
        <String, Object>{},
        <String, Object>{
          'overlay.layout.left': .1,
          'overlay.layout.top': .1,
          'overlay.layout.width': .4,
          'overlay.layout.height': .7,
        },
      ]) {
        SharedPreferences.setMockInitialValues(values);
        final defaults = await store.load();
        expect(defaults.newChatterNotifications, isFalse);
        expect(defaults.newFollowerNotifications, isTrue);
        expect(defaults.notificationSettings.raids, isTrue);
        expect(defaults.notificationSettings.subscriptions, isTrue);
        expect(defaults.notificationSettings.channelPointsRewards, isTrue);
        expect(defaults.notificationSettings.powerUps, isTrue);
        SharedPreferences.setMockInitialValues({
          ...values,
          'overlay.notifications.newChatters': true,
          'overlay.notifications.newFollowers': false,
          'overlay.notifications.subscriptions': false,
          'overlay.notifications.powerUps': false,
        });
        final partial = await store.load();
        expect(partial.newFollowerNotifications, isFalse);
        expect(
          partial.notificationSettings,
          const ChatNotificationSettings(
            newChatters: true,
            subscriptions: false,
            powerUps: false,
            newFollowers: false,
          ),
        );
      }
    },
  );

  test('each chat event preference saves and restores independently', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesOverlayLayoutStore();
    for (final settings in const [
      ChatNotificationSettings(newChatters: true),
      ChatNotificationSettings(raids: false),
      ChatNotificationSettings(subscriptions: false),
      ChatNotificationSettings(channelPointsRewards: false),
      ChatNotificationSettings(powerUps: false),
      ChatNotificationSettings(newFollowers: false),
      ChatNotificationSettings(),
    ]) {
      await store.save(
        const OverlayLayout.defaults().withNotificationSettings(settings),
      );
      expect((await store.load()).notificationSettings, settings);
    }
  });

  test(
    'notification preferences persist independently through layout changes',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = SharedPreferencesOverlayLayoutStore();
      expect((await store.load()).newChatterNotifications, isFalse);
      const events = ChatNotificationSettings(
        raids: false,
        channelPointsRewards: false,
      );
      final layout = const OverlayLayout.defaults()
          .withNotificationSettings(events)
          .withNewFollowerNotifications(false)
          .withNewChatterNotifications(true)
          .withEmoteOptions(const ThirdPartyEmoteOptions(sevenTv: true))
          .withExcludedFromCapture(true)
          .withVisibleComponents(showViewerCount: false)
          .withChatFontWeight(800)
          .withChatFontSize(18)
          .withContentOpacity(.35)
          .withBackgroundOpacity(.2)
          .withMessageLifetimeMinutes(5)
          .withGifPlayCount(3)
          .moveBy(const Offset(20, 20), viewport)
          .resizeBy(ResizeHandle.bottomRight, const Offset(20, 20), viewport);
      expect(layout.newChatterNotifications, isTrue);
      expect(layout.newFollowerNotifications, isFalse);
      final changed = events.copyWith(newChatters: true, newFollowers: false);
      expect(layout.notificationSettings, changed);
      await store.save(layout);
      final restored = await store.load();
      expect(restored.notificationSettings, changed);
      expect(restored.newChatterNotifications, isTrue);
      expect(restored.newFollowerNotifications, isFalse);
      final enabled = restored.withNewFollowerNotifications(true);
      expect(enabled.newChatterNotifications, isTrue);
      await store.save(enabled.withNewChatterNotifications(false));
      expect((await store.load()).notificationSettings, events);
    },
  );

  test('capture exclusion defaults off for new and existing layouts', () async {
    final store = SharedPreferencesOverlayLayoutStore();
    for (final values in [
      <String, Object>{},
      <String, Object>{
        'overlay.layout.left': .1,
        'overlay.layout.top': .1,
        'overlay.layout.width': .4,
        'overlay.layout.height': .7,
      },
    ]) {
      SharedPreferences.setMockInitialValues(values);
      expect((await store.load()).excludedFromCapture, isFalse);
    }
  });

  test(
    'capture exclusion survives all settings, geometry and reload',
    () async {
      final store = SharedPreferencesOverlayLayoutStore();
      for (final excluded in [true, false]) {
        SharedPreferences.setMockInitialValues({
          'overlay.capture.excluded': excluded,
        });
        final initial = await store.load();
        expect(initial.excludedFromCapture, excluded);
        final layout = initial
            .withEmoteOptions(const ThirdPartyEmoteOptions(sevenTv: true))
            .withVisibleComponents(showViewerCount: false)
            .withChatFontWeight(800)
            .withChatFontSize(18)
            .withContentOpacity(.35)
            .withBackgroundOpacity(.2)
            .withMessageLifetimeMinutes(5)
            .withGifPlayCount(3)
            .moveBy(const Offset(20, 20), viewport)
            .resizeBy(ResizeHandle.bottomRight, const Offset(20, 20), viewport);
        expect(layout.excludedFromCapture, excluded);
        await store.save(layout);
        expect((await store.load()).excludedFromCapture, excluded);
        final changed = layout.withExcludedFromCapture(!excluded);
        expect(changed.resolve(viewport), layout.resolve(viewport));
        expect(changed.emoteOptions, layout.emoteOptions);
        expect(changed.chatFontSize, 18);
        expect(changed.showViewerCount, isFalse);
        await store.save(changed);
        expect((await store.load()).excludedFromCapture, !excluded);
      }
    },
  );

  test('integrations default off for new and existing installations', () async {
    final store = SharedPreferencesOverlayLayoutStore();
    for (final values in [
      <String, Object>{},
      <String, Object>{
        'overlay.layout.left': .1,
        'overlay.layout.top': .1,
        'overlay.layout.width': .4,
        'overlay.layout.height': .7,
      },
    ]) {
      SharedPreferences.setMockInitialValues(values);
      expect((await store.load()).emoteOptions, const ThirdPartyEmoteOptions());
    }
  });

  test(
    'integration preferences survive other controls, geometry and reload',
    () async {
      final store = SharedPreferencesOverlayLayoutStore();
      for (final sevenTv in [false, true]) {
        for (final betterTtv in [false, true]) {
          SharedPreferences.setMockInitialValues({
            'overlay.integrations.sevenTv': sevenTv,
            'overlay.integrations.betterTtv': betterTtv,
          });
          final options = ThirdPartyEmoteOptions(
            sevenTv: sevenTv,
            betterTtv: betterTtv,
          );
          final initial = await store.load();
          expect(initial.emoteOptions, options);
          final layout = initial
              .withVisibleComponents(showViewerCount: false)
              .withChatFontWeight(800)
              .withChatFontSize(18)
              .withContentOpacity(.35)
              .withBackgroundOpacity(.2)
              .withMessageLifetimeMinutes(5)
              .withGifPlayCount(3)
              .moveBy(const Offset(20, 20), viewport)
              .resizeBy(
                ResizeHandle.bottomRight,
                const Offset(20, 20),
                viewport,
              );
          expect(layout.emoteOptions, options);
          await store.save(layout);
          expect((await store.load()).emoteOptions, options);
          final changed = layout.withEmoteOptions(
            options.copyWith(sevenTv: !sevenTv),
          );
          expect(changed.emoteOptions.betterTtv, betterTtv);
          expect(changed.resolve(viewport), layout.resolve(viewport));
          expect(changed.chatFontSize, 18);
        }
      }
    },
  );

  test(
    'component visibility loads defaults and survives edits and reloads',
    () async {
      final store = SharedPreferencesOverlayLayoutStore();
      SharedPreferences.setMockInitialValues({});
      expect((await store.load()).showViewerCount, isTrue);
      expect((await store.load()).showConnectionIndicator, isTrue);
      for (final viewers in [false, true]) {
        for (final connection in [false, true]) {
          SharedPreferences.setMockInitialValues({
            'overlay.components.viewerCount': viewers,
            'overlay.components.connectionIndicator': connection,
          });
          final initial = await store.load();
          expect(initial.showViewerCount, viewers);
          expect(initial.showConnectionIndicator, connection);
          final layout = initial
              .withChatFontWeight(800)
              .withChatFontSize(18)
              .withContentOpacity(0.35)
              .withBackgroundOpacity(0.2)
              .withMessageLifetimeMinutes(5)
              .withGifPlayCount(3)
              .moveBy(const Offset(20, 20), viewport)
              .resizeBy(
                ResizeHandle.bottomRight,
                const Offset(20, 20),
                viewport,
              );
          await store.save(layout);
          final loaded = await store.load();
          expect(loaded.showViewerCount, viewers);
          expect(loaded.showConnectionIndicator, connection);
          expect(
            loaded
                .withVisibleComponents(showViewerCount: !viewers)
                .showConnectionIndicator,
            connection,
          );
          expect(
            loaded
                .withVisibleComponents(showConnectionIndicator: !connection)
                .showViewerCount,
            viewers,
          );
        }
      }
    },
  );

  test(
    'content opacity persists through other settings and geometry',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = SharedPreferencesOverlayLayoutStore();
      expect((await store.load()).contentOpacity, 1);
      final layout = const OverlayLayout.defaults()
          .withContentOpacity(0.35)
          .withBackgroundOpacity(0.2)
          .withMessageLifetimeMinutes(5)
          .withGifPlayCount(3)
          .moveBy(const Offset(20, 20), viewport)
          .resizeBy(ResizeHandle.bottomRight, const Offset(20, 20), viewport);
      await store.save(layout);
      final loaded = await store.load();
      expect(loaded.contentOpacity, 0.35);
      expect(loaded.backgroundOpacity, 0.2);
      expect(loaded.messageLifetimeMinutes, 5);
      expect(loaded.gifPlayCount, 3);
    },
  );

  test(
    'content opacity loads without geometry and handles invalid values',
    () async {
      final store = SharedPreferencesOverlayLayoutStore();
      for (final entry in {
        -1.0: 0.0,
        2.0: 1.0,
        0.4: 0.4,
        double.nan: 1.0,
      }.entries) {
        SharedPreferences.setMockInitialValues({
          'overlay.content.opacity': entry.key,
        });
        expect((await store.load()).contentOpacity, entry.value);
      }
    },
  );

  test('default layout resolves inside the viewport', () {
    final rect = const OverlayLayout.defaults().resolve(viewport);
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(viewport.width));
    expect(rect.bottom, lessThanOrEqualTo(viewport.height));
  });

  test('moving clamps the chat window to the viewport', () {
    final moved = const OverlayLayout.defaults().moveBy(
      const Offset(10000, 10000),
      viewport,
    );
    final rect = moved.resolve(viewport);
    expect(rect.right, viewport.width);
    expect(rect.bottom, viewport.height);
  });

  test('resizing never goes below the minimum size', () {
    final resized = const OverlayLayout.defaults().resizeBy(
      ResizeHandle.bottomRight,
      const Offset(-10000, -10000),
      viewport,
    );
    final rect = resized.resolve(viewport);
    expect(rect.width, closeTo(OverlayLayout.minimumWidth, 0.0001));
    expect(rect.height, closeTo(OverlayLayout.minimumHeight, 0.0001));
  });

  test('normalized layout follows a resolution change', () {
    const layout = OverlayLayout(left: 0.5, top: 0.25, width: 0.4, height: 0.5);
    expect(
      layout.resolve(const Size(1000, 800)),
      const Rect.fromLTWH(500, 200, 400, 400),
    );
    expect(
      layout.resolve(const Size(2000, 1600)),
      const Rect.fromLTWH(1000, 400, 800, 800),
    );
  });
}
