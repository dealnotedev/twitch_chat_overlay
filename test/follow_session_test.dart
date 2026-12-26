import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twitch_chat_overlay/chat/chat_item.dart';
import 'package:twitch_chat_overlay/twitch/twitch_auth.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_session.dart';
import 'package:twitch_chat_overlay/twitch/twitch_helix_client.dart';
import 'package:twitch_chat_overlay/twitch/twitch_token.dart';

void main() {
  test(
    'a granted account automatically gets one v2 follow subscription',
    () async {
      final h = await _Harness.start();
      await _until(() => h.creates.isNotEmpty);
      final create = h.creates.single;
      expect(create.method, 'POST');
      expect(create.data, {
        'type': 'channel.follow',
        'version': '2',
        'condition': {
          'broadcaster_user_id': 'owner',
          'moderator_user_id': 'owner',
        },
        'transport': {'method': 'websocket', 'session_id': 'session-1'},
      });
      expect(create.headers['Authorization'], 'Bearer test');
      h.follow('first-follow');
      h.follow('first-follow');
      h.session.retryFollowSubscription();
      await h.join();
      await h.chat('still-live');
      expect(h.followers.single.id, 'follow:first-follow');
      expect(h.creates, hasLength(1));
      expect(h.deletes, isEmpty);
      expect(h.sockets, hasLength(1));
    },
  );

  test(
    'old grants lock the switch and reconnect uses the same socket',
    () async {
      expect(
        TwitchAuthClient.authorizationScopes,
        contains('moderator:read:followers'),
      );
      final h = await _Harness.start(granted: false);
      expect(h.session.state.followIssue, FollowIssue.authorizationRequired);
      h.session.retryFollowSubscription();
      await h.chat('before');
      expect(h.creates, isEmpty);
      h.auth.granted = true;
      await h.join();
      await _until(() => h.creates.isNotEmpty);
      await h.join();
      h.follow('granted');
      await h.chat('after');
      expect(h.session.state.followIssue, isNull);
      expect(h.session.state.items.map((item) => item.id), [
        'before',
        'follow:granted',
        'after',
      ]);
      expect(h.creates, hasLength(1));
      expect(h.sockets, hasLength(1));
    },
  );

  test('legacy chat stays connected without follower access', () async {
    final h = await _Harness.start(granted: false);
    await h.chat('live');
    h.follow('not-authorized');
    await h.chat('still-live');
    expect(h.session.state.followIssue, FollowIssue.authorizationRequired);
    expect(h.creates, isEmpty);
    expect(h.followers, isEmpty);
    expect(h.auth.signedOut, isFalse);
    expect(h.sockets, hasLength(1));
  });

  test('a refreshed token without follower access prevents a retry', () async {
    final pending = Completer<void>();
    final h = await _Harness.start(postGate: pending, postError: 401);
    await _until(() => h.creates.isNotEmpty);
    h.auth.granted = false;
    pending.complete();
    await _until(
      () => h.session.state.followIssue == FollowIssue.authorizationRequired,
    );
    await h.chat('still-live');
    expect(h.creates, hasLength(1));
    expect(h.auth.signedOut, isFalse);
  });

  test(
    'losing access removes the subscription and ignores late deliveries',
    () async {
      final h = await _Harness.start();
      await _until(() => h.creates.isNotEmpty);
      h.follow('authorized');
      await h.chat('before');
      h.auth.granted = false;
      await h.join();
      await _until(() => h.deletes.isNotEmpty);
      h.session.retryFollowSubscription();
      h.follow('late');
      await h.chat('live');
      expect(h.session.state.followIssue, FollowIssue.authorizationRequired);
      expect(h.followers.single.id, 'follow:authorized');
      expect(h.deletes.single.queryParameters, {'id': 'sub-1'});
      expect(h.creates, hasLength(1));
    },
  );

  test('grant changes during pending requests never create duplicate subscriptions', () async {
    final post = Completer<void>();
    final h = await _Harness.start(postGate: post);
    final delete = h.deleteGate = Completer<void>();
    await _until(() => h.creates.isNotEmpty);
    h.auth.granted = false;
    await h.join();
    h.follow('unauthorized');
    await h.chat('during');
    post.complete();
    await _until(() => h.deletes.isNotEmpty);
    h.auth.granted = true;
    await h.join();
    await h.join();
    expect(h.creates, hasLength(1));
    delete.complete();
    await _until(() => h.creates.length == 2);
    h.follow('stale');
    h.follow('current', id: 'sub-2');
    await h.chat('after');
    expect(h.followers.single.id, 'follow:current');
    expect(h.deletes, hasLength(1));
    expect(h.creates, hasLength(2));
  });

  test(
    'a transient failure leaves chat live and allows one retry at a time',
    () async {
      final h = await _Harness.start(postError: 503);
      await _until(
        () => h.session.state.followIssue == FollowIssue.unavailable,
      );
      await h.chat('during');
      h.postError = null;
      h.session.retryFollowSubscription();
      h.session.retryFollowSubscription();
      await _until(() => h.creates.length == 2);
      h.follow('retried', id: 'sub-2');
      await h.chat('after');
      expect(h.followers.single.id, 'follow:retried');
      expect(h.session.state.followIssue, isNull);
      expect(h.creates, hasLength(2));
      expect(h.deletes, isEmpty);
      expect(h.sockets, hasLength(1));
    },
  );

  test(
    'denial is isolated and a fresh grant can restore notifications',
    () async {
      final h = await _Harness.start(postError: 403);
      await _until(
        () => h.session.state.followIssue == FollowIssue.authorizationRequired,
      );
      h.session.retryFollowSubscription();
      await h.chat('during');
      expect(h.creates, hasLength(1));
      expect(h.auth.signedOut, isFalse);
      h.postError = null;
      await h.join();
      await _until(() => h.creates.length == 2);
      h.follow('restored', id: 'sub-2');
      await h.chat('after');
      expect(h.followers.single.id, 'follow:restored');
      expect(h.session.state.followIssue, isNull);
    },
  );

  test(
    'only a required authorization revocation signs the account out',
    () async {
      final h = await _Harness.start();
      await _until(() => h.creates.isNotEmpty);
      h.revoke('channel.follow');
      await _until(
        () => h.session.state.followIssue == FollowIssue.authorizationRequired,
      );
      h.follow('revoked');
      await h.chat('still-connected');
      expect(h.session.state.items.single.id, 'still-connected');
      expect(h.deletes, isEmpty);
      expect(h.auth.signedOut, isFalse);
      h.revoke('channel.chat.message');
      await _until(() => h.auth.signedOut);
      expect(h.session.state.status, ChatConnectionStatus.failure);
    },
  );

  test(
    'migration inherits the ID and a fresh connection resubscribes once',
    () async {
      final h = await _Harness.start();
      await _until(() => h.creates.isNotEmpty);
      h.frame('session_reconnect', {
        'session': {'reconnect_url': '${h.url}/migration'},
      });
      await _until(() => h.sockets.length == 2 && h.connected);
      h.follow('migrated');
      await h.chat('after-migration');
      expect(h.creates, hasLength(1));
      await h.sockets.last.close();
      await _until(() => h.creates.length == 2);
      expect(h.creates.last.data['transport']['session_id'], 'session-3');
      h.follow('reconnected', id: 'sub-2');
      await h.chat('after-reconnect');
      expect(h.followers.map((item) => item.id), [
        'follow:migrated',
        'follow:reconnected',
      ]);
      expect(h.deletes, isEmpty);
    },
  );

  test(
    'a late failed request cannot contaminate a replacement session',
    () async {
      final gate = Completer<void>();
      final h = await _Harness.start(postGate: gate, postError: 403);
      await _until(() => h.creates.isNotEmpty);
      await h.session.leave();
      h.postGate = null;
      h.postError = null;
      await h.join();
      await _until(() => h.creates.length == 2);
      gate.complete();
      h.follow('replacement', id: 'sub-2');
      await h.chat('after');
      expect(h.followers.single.id, 'follow:replacement');
      expect(h.session.state.followIssue, isNull);
    },
  );
}

class _Harness {
  final auth = _Auth();
  late final HttpServer server;
  late final EventSubTwitchChatSession session;
  final dio = Dio();
  final sockets = <WebSocket>[];
  final creates = <RequestOptions>[];
  final deletes = <RequestOptions>[];
  Completer<void>? postGate;
  Completer<void>? deleteGate;
  int? postError;
  int serial = 0;

  String get url => 'ws://127.0.0.1:${server.port}';
  bool get connected => session.state.status == ChatConnectionStatus.connected;
  Iterable<ChatFollow> get followers =>
      session.state.items.whereType<ChatFollow>();
  Future<void> join() => session.join(broadcasterId: 'owner');

  static Future<_Harness> start({
    bool granted = true,
    Completer<void>? postGate,
    int? postError,
  }) async {
    final h = _Harness();
    h.auth.granted = granted;
    h.postGate = postGate;
    h.postError = postError;
    h.server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    h.server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      h.sockets.add(socket);
      socket.listen((_) {});
      h.frame('session_welcome', {
        'session': {'id': 'session-${h.sockets.length}'},
      });
    });
    h.dio.interceptors.add(InterceptorsWrapper(onRequest: h.handle));
    h.session = EventSubTwitchChatSession(
      h.auth,
      TwitchHelixClient(h.auth, dio: h.dio),
      eventSubUrl: h.url,
    );
    addTearDown(() async {
      await h.session.leave();
      for (final socket in h.sockets) {
        await socket.close();
      }
      await h.server.close(force: true);
      h.dio.close(force: true);
    });
    await h.join();
    await _until(() => h.connected);
    return h;
  }

  void handle(RequestOptions request, RequestInterceptorHandler handler) async {
    final entries = <Map<String, Object?>>[];
    if (request.path == '/eventsub/subscriptions') {
      if (request.method == 'DELETE') {
        deletes.add(request);
        await deleteGate?.future;
      } else if (request.data['type'] == 'channel.follow') {
        creates.add(request);
        final error = postError;
        entries.add({'id': 'sub-${creates.length}'});
        await postGate?.future;
        if (error != null) {
          handler.reject(
            DioException(
              requestOptions: request,
              response: Response(requestOptions: request, statusCode: error),
            ),
          );
          return;
        }
      }
    }
    handler.resolve(
      Response(
        requestOptions: request,
        data: <String, Object?>{'data': entries},
      ),
    );
  }

  void frame(String type, Map<String, Object?> payload, {String? delivery}) =>
      sockets.last.add(
        jsonEncode({
          'metadata': {
            'message_type': type,
            'message_id': delivery ?? 'frame-${serial++}',
          },
          'payload': payload,
        }),
      );

  void follow(String delivery, {String id = 'sub-1'}) => frame('notification', {
    'subscription': {'type': 'channel.follow', 'id': id},
    'event': {'user_id': 'viewer', 'user_name': 'Viewer'},
  }, delivery: delivery);

  void revoke(String type) => frame('revocation', {
    'subscription': {'type': type, 'status': 'authorization_revoked'},
  });

  Future<void> chat(String id) async {
    frame('notification', {
      'subscription': {'type': 'channel.chat.message'},
      'event': {
        'message_id': id,
        'chatter_user_id': 'viewer',
        'chatter_user_name': 'Viewer',
        'message': {
          'fragments': [
            {'type': 'text', 'text': id},
          ],
        },
      },
    });
    await _until(() => session.state.items.any((item) => item.id == id));
    expect(connected, isTrue);
  }
}

Future<void> _until(bool Function() ready) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!ready()) {
    if (DateTime.now().isAfter(deadline)) fail('Session did not settle');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

class _Auth extends Fake implements TwitchAuth {
  bool granted = true;
  bool signedOut = false;

  @override
  Future<TwitchToken> validToken({String? rejectedAccessToken}) async =>
      TwitchToken(
        accessToken: 'test',
        refreshToken: 'refresh',
        clientId: 'client',
        userId: 'owner',
        userLogin: 'owner',
        scopes: TwitchAuthClient.authorizationScopes,
        debugMissingScopes: granted ? [] : [followerScope],
        expiresAt: DateTime.utc(2030),
      );

  @override
  Future<void> signOut() async {
    signedOut = true;
  }
}
