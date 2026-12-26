import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/overlay/compact_switch.dart';
import 'package:twitch_chat_overlay/overlay/notification_control.dart';
import 'package:twitch_chat_overlay/overlay/overlay_layout.dart';
import 'package:twitch_chat_overlay/overlay/overlay_settings_panel.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_session.dart';

void main() {
  final followers = find.byKey(
    const ValueKey('new-follower-notifications-switch'),
  );

  testWidgets('only the switch toggles a setting when its row is clicked', (
    tester,
  ) async {
    var changes = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: OverlaySettingsPanel(
              layout: const OverlayLayout.defaults(),
              onChanged: (_) => changes++,
              onChangeEnd: () {},
              onClose: () {},
              onCaptureExclusionChanged: (_) => changes++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(followers));
    for (final (key, label) in [
      ('new-chatter-notifications-switch', l10n.newChatterNotificationsLabel),
      ('raid-notifications-switch', l10n.raidNotificationsLabel),
      (
        'subscription-notifications-switch',
        l10n.subscriptionNotificationsLabel,
      ),
      (
        'channel-points-notifications-switch',
        l10n.channelPointsNotificationsLabel,
      ),
      ('power-up-notifications-switch', l10n.powerUpNotificationsLabel),
      ('new-follower-notifications-switch', l10n.newFollowerNotificationsLabel),
      ('viewer-count-switch', l10n.viewerCountComponent),
      ('connection-indicator-switch', l10n.connectionIndicatorComponent),
      ('capture-exclusion-switch', l10n.captureExclusionLabel),
      ('integration-7tv', '7TV'),
      ('integration-bttv', 'BetterTTV'),
    ]) {
      final control = find.byKey(ValueKey(key));
      expect(tester.widget<CompactSwitch>(control).label, label);
      await tester.ensureVisible(control);
      await tester.pumpAndSettle();
      final before = changes;
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(changes, before, reason: label);
      await tester.tap(control);
      await tester.pumpAndSettle();
      expect(changes, before + 1, reason: label);
    }
  });

  for (final locale in ['en', 'uk']) {
    testWidgets(
      'notifications show only labels unless action is needed ($locale)',
      (tester) async {
        var reconnects = 0;
        var saves = 0;
        var layout = const OverlayLayout.defaults();
        Future<void> showPanel(FollowIssue? issue) async {
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SizedBox(
                  width: 300,
                  child: OverlaySettingsPanel(
                    layout: layout,
                    followIssue: issue,
                    onReconnectTwitch: () => reconnects++,
                    onChanged: (value) => layout = value,
                    onChangeEnd: () => saves++,
                    onClose: () {},
                    onCaptureExclusionChanged: (_) {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.ensureVisible(followers);
          await tester.pumpAndSettle();
        }

        for (final saved in [true, false]) {
          layout = layout
              .withNewChatterNotifications(saved)
              .withNewFollowerNotifications(saved);
          await showPanel(FollowIssue.authorizationRequired);
          final l10n = AppLocalizations.of(tester.element(followers));
          final labels = [
            l10n.newChatterNotificationsLabel,
            l10n.raidNotificationsLabel,
            l10n.subscriptionNotificationsLabel,
            l10n.channelPointsNotificationsLabel,
            l10n.powerUpNotificationsLabel,
            l10n.newFollowerNotificationsLabel,
          ];
          final controls = find.byType(NotificationControl);
          final texts = find.descendant(
            of: controls,
            matching: find.byType(Text),
          );
          expect(controls, findsNWidgets(labels.length));
          expect(tester.widgetList<Text>(texts).map((text) => text.data), [
            ...labels,
            l10n.newFollowerAuthorizationRequired,
            l10n.reconnectTwitch,
          ]);
          final help = find.text(l10n.newFollowerAuthorizationRequired);
          expect(
            tester.widget<Text>(help).style?.color,
            const Color(0xFFAAA2B6),
          );
          expect(find.byIcon(Icons.lock_outline), findsOneWidget);
          expect(tester.widget<CompactSwitch>(followers).value, isFalse);
          expect(tester.widget<CompactSwitch>(followers).onChanged, isNull);
          await tester.tap(followers);
          await tester.pumpAndSettle();
          expect(saves, 0);
          expect(layout.newFollowerNotifications, saved);
          final reconnect = find.text(l10n.reconnectTwitch);
          await tester.ensureVisible(reconnect);
          await tester.pumpAndSettle();
          await tester.tap(reconnect);
          await tester.pumpAndSettle();
          expect(reconnects, 1);
          reconnects = 0;
          await showPanel(null);
          expect(reconnect, findsNothing);
          expect(help, findsNothing);
          expect(find.byIcon(Icons.lock_outline), findsNothing);
          expect(
            tester.widgetList<Text>(texts).map((text) => text.data),
            labels,
          );
          expect(tester.widget<CompactSwitch>(followers).value, saved);
          expect(tester.widget<CompactSwitch>(followers).onChanged, isNotNull);
        }

        layout = layout.withNewFollowerNotifications(true);
        await showPanel(FollowIssue.unavailable);
        final l10n = AppLocalizations.of(tester.element(followers));
        expect(find.text(l10n.newFollowerUnavailable), findsOneWidget);
        expect(find.text(l10n.reconnectTwitch), findsNothing);
        await tester.tap(followers);
        await showPanel(null);
        expect(find.text(l10n.newFollowerUnavailable), findsNothing);
        expect(layout.newFollowerNotifications, isFalse);
        await tester.tap(followers);
        await tester.pumpAndSettle();
        expect(layout.newFollowerNotifications, isTrue);
        expect(saves, 2);
      },
    );

    testWidgets('all settings remain reachable on a small screen ($locale)', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final (viewport, initialLayout) in [
        (const Size(360, 640), const OverlayLayout.defaults()),
        (const Size(640, 360), const OverlayLayout.defaults()),
        // The minimum-height chat at the bottom edge still allows scrolling.
        (
          const Size(1200, 900),
          const OverlayLayout(left: .6, top: 1, width: .3, height: 220 / 900),
        ),
        // A tall chat at the top edge has no independent settings height cap.
        (
          const Size(1200, 900),
          const OverlayLayout(left: .1, top: 0, width: .3, height: 1),
        ),
      ]) {
        await tester.binding.setSurfaceSize(viewport);
        var layout = initialLayout;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(
                size: viewport,
                textScaler: TextScaler.linear(1.3),
              ),
              child: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) => Stack(
                    children: [
                      Positioned.fromRect(
                        rect: OverlaySettingsPanel.placeBeside(
                          layout.resolve(viewport),
                          viewport,
                        ),
                        child: OverlaySettingsPanel(
                          layout: layout,
                          onChanged: (value) => setState(() => layout = value),
                          onChangeEnd: () {},
                          onClose: () {},
                          onCaptureExclusionChanged: (value) => setState(
                            () =>
                                layout = layout.withExcludedFromCapture(value),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final panel = tester.getRect(find.byType(OverlaySettingsPanel));
        final chat = layout.resolve(viewport);
        expect(panel.top, chat.top);
        expect(panel.bottom, chat.bottom);
        expect(panel.left, greaterThanOrEqualTo(0));
        expect(panel.right, lessThanOrEqualTo(viewport.width));
        expect(panel.top, greaterThanOrEqualTo(0));
        expect(panel.bottom, lessThanOrEqualTo(viewport.height));
        final connection = find.byKey(
          const ValueKey('connection-indicator-switch'),
        );
        await tester.ensureVisible(connection);
        await tester.pumpAndSettle();
        await tester.tap(connection);
        await tester.pumpAndSettle();
        expect(layout.showConnectionIndicator, isFalse);
        expect(layout.showViewerCount, isTrue);
        final viewers = find.byKey(const ValueKey('viewer-count-switch'));
        await tester.ensureVisible(viewers);
        await tester.pumpAndSettle();
        await tester.tap(viewers);
        await tester.pumpAndSettle();
        expect(layout.showViewerCount, isFalse);
        expect(layout.showConnectionIndicator, isFalse);
        final notifications = find.byKey(
          const ValueKey('new-chatter-notifications-switch'),
        );
        await tester.ensureVisible(notifications);
        await tester.pumpAndSettle();
        expect(layout.newChatterNotifications, isFalse);
        await tester.tap(notifications);
        await tester.pumpAndSettle();
        expect(layout.newChatterNotifications, isTrue);
        for (final key in [
          'raid-notifications-switch',
          'subscription-notifications-switch',
          'channel-points-notifications-switch',
          'power-up-notifications-switch',
        ]) {
          final control = find.byKey(ValueKey(key));
          await tester.ensureVisible(control);
          await tester.pumpAndSettle();
          expect(tester.widget<CompactSwitch>(control).value, isTrue);
          await tester.tap(control);
          await tester.pumpAndSettle();
          expect(tester.widget<CompactSwitch>(control).value, isFalse);
        }
        await tester.ensureVisible(followers);
        await tester.pumpAndSettle();
        expect(layout.newFollowerNotifications, isTrue);
        await tester.tap(followers);
        await tester.pumpAndSettle();
        expect(layout.newFollowerNotifications, isFalse);
        final capture = find.byKey(const ValueKey('capture-exclusion-switch'));
        await tester.ensureVisible(capture);
        await tester.pumpAndSettle();
        await tester.tap(capture);
        await tester.pumpAndSettle();
        expect(layout.excludedFromCapture, isTrue);
        final sevenTv = find.byKey(const ValueKey('integration-7tv'));
        final bttv = find.byKey(const ValueKey('integration-bttv'));
        expect(layout.emoteOptions.enabled, isFalse);
        await tester.ensureVisible(sevenTv);
        await tester.pumpAndSettle();
        await tester.tap(sevenTv);
        await tester.pumpAndSettle();
        expect(layout.emoteOptions.sevenTv, isTrue);
        expect(layout.emoteOptions.betterTtv, isFalse);
        await tester.ensureVisible(bttv);
        await tester.pumpAndSettle();
        await tester.tap(bttv);
        await tester.pumpAndSettle();
        expect(layout.emoteOptions.betterTtv, isTrue);
        expect(layout.newChatterNotifications, isTrue);
        expect(layout.newFollowerNotifications, isFalse);
        expect(layout.excludedFromCapture, isTrue);
        expect(
          find.text(locale == 'en' ? 'Integrations' : 'Інтеграції'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('close-settings')).hitTestable(),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }
}
