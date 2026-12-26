import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/overlay/compact_switch.dart';
import 'package:twitch_chat_overlay/overlay/component_visibility_control.dart';

void main() {
  for (final locale in ['en', 'uk']) {
    testWidgets(
      'indicator rows show only labels and toggle independently ($locale)',
      (tester) async {
        var viewers = true;
        var connection = true;
        var width = 320.0;
        late StateSetter update;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  update = setState;
                  return SizedBox(
                    width: width,
                    child: ComponentVisibilityControl(
                      showViewerCount: viewers,
                      showConnectionIndicator: connection,
                      onShowViewerCountChanged: (value) =>
                          setState(() => viewers = value),
                      onShowConnectionIndicatorChanged: (value) =>
                          setState(() => connection = value),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final viewerSwitch = find.byKey(const ValueKey('viewer-count-switch'));
        final connectionSwitch = find.byKey(
          const ValueKey('connection-indicator-switch'),
        );
        expect(find.byType(CompactSwitch), findsNWidgets(2));
        expect(find.byType(Text), findsNWidgets(2));
        expect(
          find.text(locale == 'en' ? 'Viewer count' : 'Лічильник глядачів'),
          findsOneWidget,
        );
        expect(
          find.text(
            locale == 'en' ? 'Connection indicator' : 'Індикатор підключення',
          ),
          findsOneWidget,
        );

        void expectRows() {
          expect(
            tester.getCenter(viewerSwitch).dx,
            tester.getCenter(connectionSwitch).dx,
          );
          expect(
            tester.getBottomLeft(viewerSwitch).dy,
            lessThan(tester.getTopLeft(connectionSwitch).dy),
          );
        }

        expectRows();
        expect(tester.widget<CompactSwitch>(viewerSwitch).value, isTrue);
        expect(tester.widget<CompactSwitch>(connectionSwitch).value, isTrue);
        await tester.tap(viewerSwitch);
        await tester.pumpAndSettle();
        expect(viewers, isFalse);
        expect(connection, isTrue);
        expect(tester.widget<CompactSwitch>(viewerSwitch).value, isFalse);
        expect(tester.widget<CompactSwitch>(connectionSwitch).value, isTrue);
        await tester.tap(connectionSwitch);
        await tester.pumpAndSettle();
        expect(viewers, isFalse);
        expect(connection, isFalse);
        update(() => width = 700);
        await tester.pumpAndSettle();
        expectRows();
        expect(tester.widget<CompactSwitch>(viewerSwitch).value, isFalse);
        expect(tester.widget<CompactSwitch>(connectionSwitch).value, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
