import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:observable_state/observable_state.dart';
import 'package:twitch_chat_overlay/chat/chat_item.dart';
import 'package:twitch_chat_overlay/chat/chat_panel_view_model.dart';
import 'package:twitch_chat_overlay/chat/notification_settings.dart';
import 'package:twitch_chat_overlay/twitch/twitch_auth.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_session.dart';
import 'package:twitch_chat_overlay/twitch/twitch_helix_client.dart';
import 'package:twitch_chat_overlay/twitch/twitch_recent_messages.dart';

import 'twitch_emotes_test.dart' as fixtures;
import 'twitch_recent_messages_test.dart' show line, timestamp;

const _defaults = ChatNotificationSettings();
const _muted = ChatNotificationSettings(
  raids: false,
  subscriptions: false,
  channelPointsRewards: false,
  powerUps: false,
);

void main() {
  test(
    'authorized follows keep arriving while hidden on the same subscription',
    () async {
      final hidden = _defaults.copyWith(newFollowers: false);
      final h = await _Chat.start(settings: hidden);
      await h.followStarted.future.timeout(const Duration(seconds: 5));
      await h.message('before');
      expect(h.followRequests, ['POST']);
      expect(h.session.state.followIssue, isNull);
      h.follow('first');
      await h.message('between');
      expect(h.ids, ['before', 'between']);
      final first = h.session.state.items.whereType<ChatFollow>().single;
      h.configure(_defaults);
      expect(h.ids, ['before', 'follow:first', 'between']);
      expect(h.items[1], same(first));

      h.configure(hidden);
      h.follow('second');
      await h.message('after');
      expect(h.ids, ['before', 'between', 'after']);
      h.configure(_defaults);
      await h.message('visible');
      expect(h.ids, [
        'before',
        'follow:first',
        'between',
        'follow:second',
        'after',
        'visible',
      ]);
      expect(h.followRequests, ['POST']);
      expect(h.sockets, hasLength(1));
      expect(h.session.state.status, ChatConnectionStatus.connected);
    },
  );

  test(
    'each switch hides and restores existing cards without reconnecting',
    () async {
      final h = await _Chat.start();
      await h.batch('initial');
      final initial = [
        'raid-initial',
        'sub-initial',
        'redemption:initial',
        'bits:initial',
        'chat-initial',
      ];
      expect(h.ids, initial);
      final originalTime = h.items.first.receivedAt;
      final cases = {
        'raid-initial': _defaults.copyWith(raids: false),
        'sub-initial': _defaults.copyWith(subscriptions: false),
        'redemption:initial': _defaults.copyWith(channelPointsRewards: false),
        'bits:initial': _defaults.copyWith(powerUps: false),
      };
      for (final entry in cases.entries) {
        h.configure(entry.value);
        expect(h.ids, initial.where((id) => id != entry.key));
      }
      h.configure(_muted);
      await h.batch('muted');
      expect(h.ids, ['chat-initial', 'chat-muted']);
      expect(h.session.state.items, hasLength(10));
      final restored = h.received('bits:muted');
      h.configure(_defaults);
      expect(h.ids, [
        ...initial,
        'raid-muted',
        'sub-muted',
        'redemption:muted',
        'bits:muted',
        'chat-muted',
      ]);
      expect((await restored).messages.items.first.receivedAt, originalTime);
      expect(h.sockets, hasLength(1));
      expect(h.session.state.status, ChatConnectionStatus.connected);
    },
  );

  test(
    'muting shared notices and payment cards preserves viewer content',
    () async {
      final h = await _Chat.start(settings: _muted);
      h.notice('raid', 'shared_chat_raid');
      h.notice('gift', 'shared_chat_sub_gift');
      h.notice('resub', 'shared_chat_resub', text: 'Hello chat!');
      h.notice('announcement', 'announcement');
      await h.message('highlight', type: 'channel_points_highlighted');
      await h.message('giant', type: 'power_ups_gigantified_emote');
      await h.message('effect', type: 'power_ups_message_effect');
      await h.message('cheer', bits: 100);
      expect(h.ids, [
        'resub',
        'announcement',
        'highlight',
        'giant',
        'effect',
        'cheer',
      ]);
      final messages = h.items.whereType<ChatUserMessage>().toList();
      expect(messages.first.userId, 'viewer');
      expect(messages.first.sourceChannel, 'Other');
      expect(messages.first.fragments.single.text, 'Hello chat!');
      expect(messages[1].messageType, 'channel_points_highlighted');
      expect(messages[2].fragments.single, isA<ChatEmoteFragment>());
      expect(messages[3].messageType, 'power_ups_message_effect');
      expect(messages.last.bits, 100);
      expect(h.items.whereType<ChatNotice>().single.noticeType, 'announcement');
      h.configure(_defaults);
      expect(h.ids.take(4), ['raid', 'gift', 'resub', 'announcement']);
      expect(h.items.first, isA<ChatRaid>());
      final original = h.items[2] as ChatNotice;
      expect(original.noticeType, 'shared_chat_resub');
      expect(original.fragments.single.text, 'Hello chat!');
    },
  );

  test(
    'late history and live duplicates follow the current switches together',
    () async {
      final h = await _Chat.start(loadHistory: true);
      h.notice('visible', 'sub');
      await h.message('before');
      h.configure(_muted);
      expect(h.ids, ['before']);
      h.notice('hidden', 'raid');
      h.notice('converted', 'resub', text: 'Live text');
      await h.message('after');
      expect(h.ids, ['before', 'converted', 'after']);

      final loaded = h.received('history');
      h.history.complete([
        _historicalNotice('visible', 'sub'),
        _historicalNotice('hidden', 'raid'),
        _historicalNotice('converted', 'resub', 'Old text'),
        _historicalNotice('old-gift', 'subgift'),
        _historicalNotice('old-resub', 'resub', 'History text'),
        _historicalNotice('old-raid', 'raid'),
        line('history'),
      ]);
      await loaded;
      expect(h.ids, ['old-resub', 'history', 'before', 'converted', 'after']);
      final previous = h.items.first as ChatUserMessage;
      expect(previous.isHistorical, isTrue);
      expect(previous.fragments.single.text, 'History text');
      final converted = h.items.singleWhere(
        (item) => item.id == 'converted',
      ) as ChatUserMessage;
      expect(converted.isHistorical, isFalse);
      expect(converted.fragments.single.text, 'Live text');
      h.configure(_defaults);
      expect(h.ids, [
        'old-gift',
        'old-resub',
        'old-raid',
        'history',
        'visible',
        'before',
        'hidden',
        'converted',
        'after',
      ]);
      expect(h.items[1], isA<ChatNotice>());
      expect(h.items[6], isA<ChatRaid>());
      expect(h.items[7].receivedAt, converted.receivedAt);
      expect((h.items[7] as ChatNotice).fragments.single.text, 'Live text');
      h.configure(_muted);
      expect(h.ids, ['old-resub', 'history', 'before', 'converted', 'after']);
    },
  );
}

String _historicalNotice(String id, String type, [String text = '']) => line(
  id,
  command: 'USERNOTICE',
  tags: 'msg-id=$type;system-msg=Notice',
  text: ':$text',
);

class _Chat {
  final sockets = <WebSocket>[];
  final followRequests = <String>[];
  final followStarted = Completer<void>();
  final history = Completer<List<String>>();
  late final EventSubTwitchChatSession session;
  late final ChatPanelViewModel panel;
  late final Observable<TwitchAuthState> authState;
  late final chatState = Observable.of(() => session.state, session.states);
  int serial = 0;
  List<ChatItem> get items => panel.timeline.current.messages.items;
  Iterable<String> get ids => items.map((item) => item.id);

  ChatPanelConfig config(ChatNotificationSettings settings) => ChatPanelConfig(
    notificationSettings: settings,
    interactive: true,
    messageLifetimeMinutes: 0,
    send: session.send,
    loadEmotes: session.loadEmotes,
  );

  void configure(ChatNotificationSettings settings) =>
      panel.update(auth: authState, chat: chatState, config: config(settings));

  static Future<_Chat> start({
    ChatNotificationSettings settings = _defaults,
    bool loadHistory = false,
  }) async {
    final h = _Chat();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      h.sockets.add(socket);
      socket.listen((_) {});
      socket.add(
        jsonEncode({
          'metadata': {'message_type': 'session_welcome'},
          'payload': {
            'session': {'id': 'session'},
          },
        }),
      );
    });
    final historyStarted = Completer<void>();
    final dio = fixtures.mockDio((request, handler) async {
      if (request.path == '/eventsub/subscriptions' &&
          (request.method == 'DELETE' ||
              request.data['type'] ==
                  TwitchHelixClient.followSubscriptionType)) {
        h.followRequests.add(request.method);
        if (!h.followStarted.isCompleted) h.followStarted.complete();
        fixtures.reply(request, handler, {
          'data': [
            {'id': 'follow-subscription'},
          ],
        });
        return;
      }
      if (request.path == '/recent-messages/owner') {
        historyStarted.complete();
        fixtures.reply(request, handler, {'messages': await h.history.future});
        return;
      }
      fixtures.reply(request, handler, {
        'data': [
          if (request.path == '/users') {'id': 'owner', 'login': 'owner'},
        ],
      });
    });
    final auth = fixtures.FakeAuth()..token = fixtures.makeToken(user: 'owner');
    final helix = TwitchHelixClient(auth, dio: dio);
    final url = 'ws://127.0.0.1:${server.port}';
    h.session = EventSubTwitchChatSession(
      auth,
      helix,
      eventSubUrl: url,
      history: loadHistory ? TwitchRecentMessages(dio: dio) : null,
    );
    h.authState = Observable.value(
      TwitchAuthState(status: TwitchAuthStatus.signedIn, token: auth.token),
    );
    h.panel = ChatPanelViewModel(
      auth: h.authState,
      chat: h.chatState,
      config: h.config(settings),
    );
    addTearDown(() async {
      h.panel.dispose();
      if (!h.history.isCompleted) h.history.complete([]);
      await h.session.leave();
      for (final socket in h.sockets) {
        await socket.close();
      }
      await server.close(force: true);
      dio.close(force: true);
    });
    final connected = h.session.states.firstWhere(
      (s) => s.status == ChatConnectionStatus.connected,
    );
    await h.session.join(broadcasterId: 'owner');
    await connected.timeout(const Duration(seconds: 5));
    if (loadHistory) {
      await historyStarted.future.timeout(const Duration(seconds: 5));
    }
    return h;
  }

  Future<ChatTimelineState> received(String id) => panel.timeline.changes
      .firstWhere((state) => state.messages.items.any((item) => item.id == id))
      .timeout(const Duration(seconds: 5));

  void event(String type, Map<String, Object?> data, {String? delivery}) {
    serial++;
    final time = DateTime.fromMillisecondsSinceEpoch(
      timestamp + serial,
      isUtc: true,
    );
    sockets.single.add(
      jsonEncode({
        'metadata': {
          'message_type': 'notification',
          'message_id': delivery ?? 'delivery-$serial',
          'message_timestamp': time.toIso8601String(),
          'subscription_type': type,
        },
        'payload': {
          if (type == TwitchHelixClient.followSubscriptionType)
            'subscription': {'type': type, 'id': 'follow-subscription'},
          'event': data,
        },
      }),
    );
  }

  void follow(String delivery) =>
      event(TwitchHelixClient.followSubscriptionType, {
        'user_id': delivery,
        'user_name': 'Viewer',
        'broadcaster_user_id': 'owner',
      }, delivery: delivery);

  Future<void> batch(String key) {
    notice('raid-$key', 'raid');
    notice('sub-$key', 'sub');
    event(TwitchHelixClient.rewardSubscriptionType, {
      'id': key,
      'user_id': 'viewer',
      'user_name': 'Viewer',
      'reward': {'id': 'reward', 'title': 'Hydrate', 'cost': 25},
    });
    event(TwitchHelixClient.bitsSubscriptionType, {
      'type': 'power_up',
      'user_id': 'viewer',
      'user_name': 'Viewer',
      'bits': 25,
      'power_up': {'type': 'celebration'},
    }, delivery: key);
    return message('chat-$key');
  }

  void notice(String id, String type, {String? text}) =>
      event('channel.chat.notification', {
        'message_id': id,
        'notice_type': type,
        'system_message': 'Notice',
        'chatter_user_id': 'viewer',
        'chatter_user_name': 'Viewer',
        if (type.endsWith('raid'))
          type: {'user_name': 'Raider', 'viewer_count': 42},
        if (type.startsWith('shared_chat_'))
          'source_broadcaster_user_name': 'Other',
        if (text != null)
          'message': {
            'fragments': [
              {'type': 'text', 'text': text},
            ],
          },
      });

  Future<void> message(String id, {String type = 'text', int? bits}) async {
    final arrived = received(id);
    event('channel.chat.message', {
      'message_id': id,
      'message_type': type,
      'chatter_user_id': 'viewer',
      'chatter_user_name': 'Viewer',
      if (bits != null) 'cheer': {'bits': bits},
      'message': {
        'fragments': [
          if (type == 'power_ups_gigantified_emote')
            {
              'type': 'emote',
              'text': 'Kappa',
              'emote': {'id': '25'},
            }
          else
            {'type': 'text', 'text': id},
        ],
      },
    });
    await arrived;
  }
}
