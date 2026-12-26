import 'package:flutter_test/flutter_test.dart';
import 'package:twitch_chat_overlay/chat/chat_item.dart';
import 'package:twitch_chat_overlay/chat/chat_mutation.dart';
import 'package:twitch_chat_overlay/chat/notification_filter.dart';
import 'package:twitch_chat_overlay/chat/notification_settings.dart';
import 'package:twitch_chat_overlay/twitch/chat_event_mapper.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_actions.dart';
import 'package:twitch_chat_overlay/twitch/twitch_recent_messages.dart';

void main() {
  const defaults = ChatNotificationSettings();
  const muted = ChatNotificationSettings(
    raids: false,
    subscriptions: false,
    channelPointsRewards: false,
    powerUps: false,
    newFollowers: false,
  );
  final time = DateTime.utc(2026, 6, 1);

  ChatNotice notice(
    String type, {
    List<Map<String, Object?>> fragments = const [],
  }) =>
      (const TwitchChatEventMapper().map({
            'metadata': {'subscription_type': 'channel.chat.notification'},
            'payload': {
              'event': {
                'message_id': 'live',
                'notice_type': type,
                'system_message': 'Notice',
                'chatter_user_id': 'viewer',
                'chatter_user_name': 'Viewer',
                if (type.startsWith('shared_chat_'))
                  'source_broadcaster_user_name': 'Partner',
                'color': '#123456',
                'badges': [
                  {'set_id': 'subscriber', 'id': '1'},
                ],
                'message': {'fragments': fragments},
              },
            },
          }) as AddChatItem).item
          as ChatNotice;

  ChatNotice history(String tags, {String text = ''}) =>
      (parseRecentMessage(
            '@id=history;tmi-sent-ts=1788690000000;user-id=viewer;'
            'display-name=Viewer;$tags :tmi.twitch.tv USERNOTICE #owner :$text',
            channelLogin: 'owner',
          ) as AddChatItem).item
          as ChatNotice;

  test('arrivals and follows use independent visibility settings', () {
    final arrival = ChatChatterArrival(
      id: 'arrival',
      receivedAt: time,
      userId: 'viewer',
      userName: 'Viewer',
    );
    final follow = ChatFollow(
      id: 'follow',
      receivedAt: time,
      userId: 'viewer',
      userName: 'Viewer',
    );
    final arrivalsOnly = muted.copyWith(newChatters: true);
    expect(filterNotification(arrival, defaults), isNull);
    expect(filterNotification(follow, defaults), same(follow));
    expect(filterNotification(arrival, arrivalsOnly), same(arrival));
    expect(filterNotification(follow, arrivalsOnly), isNull);
    expect(filterNotification(follow, defaults), same(follow));
  });

  test('subscription notices include gifts, paid upgrades and Shared Chat', () {
    const noSubs = ChatNotificationSettings(subscriptions: false);
    for (final type in [
      'sub',
      'resub',
      'sub_gift',
      'community_sub_gift',
      'gift_paid_upgrade',
      'prime_paid_upgrade',
      'pay_it_forward',
    ]) {
      for (final name in [type, 'shared_chat_$type']) {
        final item = notice(name);
        expect(filterNotification(item, defaults), same(item));
        expect(filterNotification(item, noSubs), isNull, reason: name);
      }
    }
    for (final type in [
      'sub',
      'resub',
      'subgift',
      'anonsubgift',
      'submysterygift',
      'anonsubmysterygift',
      'giftpaidupgrade',
      'anongiftpaidupgrade',
      'primepaidupgrade',
      'standardpayforward',
      'communitypayforward',
      'extendsub',
    ]) {
      final item = history('msg-id=$type');
      expect(filterNotification(item, noSubs), isNull, reason: type);
    }
    expect(
      filterNotification(
        notice(
          'sub',
          fragments: [
            {'type': 'text', 'text': '   '},
          ],
        ),
        noSubs,
      ),
      isNull,
    );
  });

  test('a muted resub keeps viewer content without making it actionable', () {
    final original = notice(
      'shared_chat_resub',
      fragments: [
        {'type': 'text', 'text': 'Hello '},
        {
          'type': 'emote',
          'text': 'Kappa',
          'emote': {'id': '25'},
        },
      ],
    );
    final text = filterNotification(original, muted) as ChatUserMessage;
    expect(text.id, original.id);
    expect(text.receivedAt, original.receivedAt);
    expect(text.isHistorical, isFalse);
    expect(text.userId, 'viewer');
    expect(text.userName, 'Viewer');
    expect(text.sourceChannel, 'Partner');
    expect(text.color, '#123456');
    expect(text.badges.single.setId, 'subscriber');
    expect(text.fragments, same(original.fragments));
    expect(text.fragments.last, isA<ChatEmoteFragment>());
    expect(text.messageType, 'text');
    expect(text.fromNotice, isTrue);
    expect(
      canDeleteTwitchMessage(text, 'owner', now: text.receivedAt),
      isFalse,
    );
    expect(filterNotification(original, defaults), same(original));
    expect(
      filterNotification(original, muted.copyWith(raids: true)),
      same(text),
    );
    final replacement = notice(
      'resub',
      fragments: [
        {'type': 'text', 'text': 'New text'},
      ],
    );
    expect(replacement.id, original.id);
    final updated = filterNotification(replacement, muted) as ChatUserMessage;
    expect(updated.fragments.single.text, 'New text');
  });

  test(
    'historical Shared Chat notices use the source type and keep emotes',
    () {
      const shared = 'msg-id=sharedchatnotice;source-msg-id=';
      final original = history(
        '${shared}resub;emotes=25:0-4;source-room-name=Partner',
        text: 'Kappa',
      );
      final message = filterNotification(original, muted) as ChatUserMessage;
      expect(message.isHistorical, isTrue);
      expect(message.userId, 'viewer');
      expect(message.sourceChannel, 'Partner');
      expect(message.fragments.single, isA<ChatEmoteFragment>());
      expect(filterNotification(history('${shared}raid'), muted), isNull);
      final announcement = history('${shared}announcement', text: 'News');
      expect(filterNotification(announcement, muted), same(announcement));
    },
  );

  test(
    'raids include cards and fallback notices without hiding other notices',
    () {
      for (final item in <ChatItem>[
        ChatRaid(
          id: 'raid',
          receivedAt: time,
          userName: 'Host',
          viewerCount: 10,
        ),
        notice('raid'),
        notice('shared_chat_raid'),
        notice('unraid'),
      ]) {
        expect(filterNotification(item, defaults), same(item));
        expect(
          filterNotification(
            item,
            const ChatNotificationSettings(raids: false),
          ),
          isNull,
        );
      }
      for (final type in [
        'announcement',
        'shared_chat_announcement',
        'gifted_drops_summary',
        'bits_badge_tier',
        'charity_donation',
        'watch_streak',
        'unknown',
      ]) {
        final item = notice(type);
        expect(filterNotification(item, muted), same(item), reason: type);
      }
    },
  );

  test('reward and Power-up receipts are independent of viewer messages', () {
    final reward = ChatRewardRedemption(
      id: 'reward',
      receivedAt: time,
      userId: 'viewer',
      userName: 'Viewer',
      rewardId: 'reward-id',
      rewardTitle: 'Play',
      cost: 500,
      userInput: 'Hi',
    );
    final powerUp = ChatPowerUp(
      id: 'power-up',
      receivedAt: time,
      userId: 'viewer',
      userName: 'Viewer',
      type: ChatPowerUpType.celebration,
      bits: 25,
    );
    const noRewards = ChatNotificationSettings(channelPointsRewards: false);
    const noPowerUps = ChatNotificationSettings(powerUps: false);
    expect(filterNotification(reward, noRewards), isNull);
    expect(filterNotification(powerUp, noRewards), same(powerUp));
    expect(filterNotification(powerUp, noPowerUps), isNull);
    expect(filterNotification(reward, noPowerUps), same(reward));
    for (final type in [
      'text',
      'channel_points_highlighted',
      'power_ups_message_effect',
      'power_ups_gigantified_emote',
    ]) {
      final item = ChatUserMessage(
        id: type,
        receivedAt: time,
        userId: 'viewer',
        userName: 'Viewer',
        color: null,
        badges: const [],
        fragments: const [ChatTextFragment(text: 'Hi')],
        messageType: type,
        bits: type == 'text' ? 25 : null,
        reply: null,
        sourceChannel: null,
      );
      expect(filterNotification(item, muted), same(item));
    }
  });
}
