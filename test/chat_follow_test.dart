import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twitch_chat_overlay/chat/chat_event_card.dart';
import 'package:twitch_chat_overlay/chat/chat_item.dart';
import 'package:twitch_chat_overlay/chat/chat_message_actions.dart';
import 'package:twitch_chat_overlay/chat/chat_mutation.dart';
import 'package:twitch_chat_overlay/chat/chat_timeline.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/overlay/background_opacity.dart';
import 'package:twitch_chat_overlay/twitch/chat_event_mapper.dart';

import 'chat_message_actions_test.dart' as fixtures;

void main() {
  ChatMutation? mapFollow({
    String? id = 'delivery',
    String? userId = 'viewer',
    String? userName = 'Viewer',
    String? followedAt = '2026-09-05T10:00:00Z',
  }) => const TwitchChatEventMapper().map({
    'metadata': {
      'subscription_type': 'channel.follow',
      'message_id': id,
      'message_timestamp': '2026-09-05T10:00:01Z',
    },
    'payload': {
      'event': {
        'user_id': userId,
        'user_name': userName,
        'followed_at': followedAt,
      },
    },
  });

  test('follows use the delivery ID, viewer identity and follow time', () {
    final follow = (mapFollow() as AddChatItem).item as ChatFollow;
    expect(follow.id, 'follow:delivery');
    expect(follow.userId, 'viewer');
    expect(follow.userName, 'Viewer');
    expect(follow.receivedAt, DateTime.utc(2026, 9, 5, 10));
    final fallback = mapFollow(followedAt: 'invalid') as AddChatItem;
    expect(fallback.item.receivedAt, DateTime.utc(2026, 9, 5, 10, 0, 1));
    expect(mapFollow(id: null), isNull);
    expect(mapFollow(userId: ''), isNull);
    expect(mapFollow(userName: null), isNull);
  });

  test('redelivery is ignored but a later follow can be shown', () {
    final timeline = ChatTimeline();
    expect(timeline.apply(mapFollow()!), isTrue);
    expect(timeline.apply(mapFollow()!), isFalse);
    expect(timeline.apply(mapFollow(id: 'next')!), isTrue);
    expect(timeline.apply(const ClearUserMessages('other')), isFalse);
    expect(timeline.apply(const ClearUserMessages('viewer')), isTrue);
    expect(timeline.items, isEmpty);
  });

  TextSpan nameSpan(WidgetTester tester) {
    final text = tester.widget<Text>(
      find.descendant(of: find.byType(FollowCard), matching: find.byType(Text)),
    );
    return (text.textSpan! as TextSpan).children!
        .whereType<TextSpan>()
        .singleWhere((span) => span.text == 'Viewer');
  }

  testWidgets('follow cards reuse chat color and have no message actions', (
    tester,
  ) async {
    final follow = (mapFollow() as AddChatItem).item;
    await tester.pumpWidget(
      fixtures.app([fixtures.message('first'), follow], fontWeight: 600),
    );
    expect(find.textContaining('Viewer followed the channel'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(nameSpan(tester).style?.color, const Color(0xFFBF94FF));
    expect(nameSpan(tester).style?.fontWeight, FontWeight.w800);
    expect(
      find.ancestor(
        of: find.byType(FollowCard),
        matching: find.byType(ChatMessageActions),
      ),
      findsNothing,
    );
  });

  testWidgets('Ukrainian follow wraps at large text size on transparent chat', (
    tester,
  ) async {
    final follow = (mapFollow() as AddChatItem).item as ChatFollow;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('uk'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BackgroundOpacity(
            opacity: 0,
            child: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
              child: SizedBox(width: 150, child: FollowCard(follow: follow)),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Новий фоловер — Viewer'), findsOneWidget);
    expect(nameSpan(tester).style?.color, Colors.white);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.favorite)).size,
      closeTo(25.2, 0.01),
    );
  });
}
