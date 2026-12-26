// Run from the repository root: flutter test tool/readme_previews.dart
// Renders the production chat widgets offline with local fixtures.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:observable_state/observable_state.dart';
import 'package:twitch_chat_overlay/chat/chat_item.dart';
import 'package:twitch_chat_overlay/chat/chat_panel.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/overlay/background_opacity.dart';
import 'package:twitch_chat_overlay/twitch/twitch_auth.dart';
import 'package:twitch_chat_overlay/twitch/twitch_badges.dart';
import 'package:twitch_chat_overlay/twitch/twitch_chat_session.dart';
import 'package:twitch_chat_overlay/twitch/twitch_token.dart';

const _kappa = ChatEmoteFragment(text: 'Kappa', id: '25', animated: false);
const _lul = ChatEmoteFragment(text: 'LUL', id: '425618', animated: false);
const _streamer = 'DealnoteDev';
const _modUrl =
    'https://static-cdn.jtvnw.net/badges/v1/3267646d-33f0-4b17-b3df-f923a41db1d0/2';
final _time = DateTime.utc(2026, 12, 1, 23, 49, 15);
int _nextId = 0;

ChatUserMessage _message(
  String name,
  String text,
  String color, {
  List<ChatFragment> after = const [],
  bool moderator = false,
  String type = 'text',
  ChatReply? reply,
}) => ChatUserMessage(
  id: 'preview-${_nextId++}',
  receivedAt: _time,
  userId: name.toLowerCase(),
  userName: name,
  color: color,
  badges: moderator
      ? const [ChatBadge(setId: 'moderator', id: '1', info: '')]
      : const [],
  fragments: [
    ChatTextFragment(text: text),
    ...after,
  ],
  messageType: type,
  bits: null,
  reply: reply,
  sourceChannel: null,
);

List<ChatItem> _conversation() {
  final ammo = _message('jayb', 'you had 8 rounds', '#FF91B8');
  return [
    _message('mags', 'stick the rez', '#73C6FF', moderator: true),
    _message('calski', 'did he get up?', '#61E7CD'),
    _message('calski', 'nvm ', '#61E7CD', after: const [_lul]),
    ammo,
    _message(
      'em_92',
      'sword was loaded too ',
      '#FFCA69',
      after: const [_kappa],
      reply: ChatReply(
        parentMessageId: ammo.id,
        parentUserName: ammo.userName,
        parentMessageBody: ammo.fragments.single.text,
      ),
    ),
    _message('noah_k', '@$_streamer STAIRS', '#C7ABFF'),
    _message('noah_k', 'THERES TWO', '#C7ABFF'),
  ];
}

List<ChatItem> _moments() => [
  ChatNotice(
    id: 'subscription',
    receivedAt: _time,
    noticeType: 'resub',
    systemMessage: 'em_92 subscribed for 12 months!',
    userName: 'em_92',
    color: '#FFCA69',
    badges: const [],
    fragments: const [ChatTextFragment(text: 'i tabbed out for ten seconds')],
  ),
  _message(
    'calski',
    '@$_streamer pause it when you come around the corner',
    '#61E7CD',
    type: 'channel_points_highlighted',
  ),
  ChatRewardRedemption(
    id: 'reward',
    receivedAt: _time,
    userId: 'em_92',
    userName: 'em_92',
    rewardId: 'replay',
    rewardTitle: 'Run it back',
    cost: 500,
    userInput: '',
  ),
  _message(
    'mags',
    'top of the stairs. right there',
    '#73C6FF',
    moderator: true,
  ),
  ChatRaid(
    id: 'raid',
    receivedAt: _time,
    userName: 'julesLIVE',
    viewerCount: 23,
  ),
  _message('julesLIVE', 'did we make it in time?', '#ED86C7'),
  _message(
    'jayb',
    'for the death screen yeah ',
    '#FF91B8',
    after: const [_lul],
  ),
];

Future<ui.Image> _loadFixture(WidgetTester tester, String file) async {
  final image = await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(
      File('docs/images/sources/$file').readAsBytesSync(),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  });
  return image!;
}

void main() {
  testWidgets('render gameplay and chat detail previews', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final (family, fonts) in [
      ('Inter', ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']),
      ('MaterialIcons', <String>[]),
    ]) {
      final loader = FontLoader(family);
      if (family == 'MaterialIcons') {
        loader.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      } else {
        for (final font in fonts) {
          loader.addFont(rootBundle.load('assets/fonts/inter/Inter-$font.ttf'));
        }
      }
      await loader.load();
    }
    final handles = <ImageStreamCompleterHandle>[];
    for (final (url, file) in [
      (_kappa.imageUrl, 'kappa.png'),
      (_lul.imageUrl, 'lul.png'),
      (_modUrl, 'moderator.png'),
    ]) {
      final decoded = await _loadFixture(tester, file);
      final completer = OneFrameImageStreamCompleter(
        Future.value(ImageInfo(image: decoded)),
      );
      handles.add(completer.keepAlive());
      PaintingBinding.instance.imageCache.putIfAbsent(
        CachedNetworkImageProvider(url),
        () => completer,
      );
    }
    addTearDown(() {
      for (final handle in handles) {
        handle.dispose();
      }
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    });

    final scene = await _loadFixture(tester, 'hunt-showdown.jpg');
    addTearDown(scene.dispose);
    for (final details in [false, true]) {
      final items = details ? _moments() : _conversation();
      final pixelRatio = details ? 2.0 : 1.5;
      final sceneSize = Size(scene.width.toDouble(), scene.height.toDouble());
      await tester.binding.setSurfaceSize(
        details ? const Size(424, 494) : sceneSize / pixelRatio,
      );
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            scrollbars: false,
          ),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(
            brightness: Brightness.dark,
            fontFamily: 'Inter',
            textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'Inter'),
          ),
          home: RepaintBoundary(
            key: key,
            child: details
                ? Material(
                    color: const Color(0xFF111114),
                    child: _chat(items, interactive: true),
                  )
                : _gameplay(scene, items),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Preloaded image decodes complete outside the widget test's fake clock.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<RawImage>(find.byType(RawImage))
            .every((image) => image.image != null),
        isTrue,
      );
      // The scrolling list can silently clip older messages.
      final area = tester.getRect(
        find.byKey(const ValueKey('chat-message-area')),
      );
      for (final item in items) {
        final row = tester.getRect(find.byKey(ValueKey(item.id)));
        expect(row.top, greaterThanOrEqualTo(area.top), reason: item.id);
        expect(row.bottom, lessThanOrEqualTo(area.bottom), reason: item.id);
      }
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: pixelRatio);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('docs/images/${details ? 'chat-highlights' : 'chat-overlay'}.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}

Widget _gameplay(ui.Image scene, List<ChatItem> items) {
  const opacity = .38;
  return Material(
    child: Stack(
      alignment: Alignment.centerRight,
      fit: StackFit.expand,
      children: [
        RawImage(
          image: scene,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.none,
        ),
        Positioned(
          right: 16,
          width: 364,
          height: 350,
          child: BackgroundOpacity(
            opacity: opacity,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF111114).withValues(alpha: opacity),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF9146FF)
                      .withValues(alpha: .2 * opacity),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _chat(items, interactive: false),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _chat(List<ChatItem> items, {required bool interactive}) => ChatPanel(
  authSource: Observable.value(
    TwitchAuthState(
      status: TwitchAuthStatus.signedIn,
      token: TwitchToken(
        accessToken: 'preview-only',
        refreshToken: 'preview-only',
        clientId: 'preview',
        userId: 'broadcaster',
        userLogin: _streamer.toLowerCase(),
        scopes: const [],
        expiresAt: DateTime.utc(2099),
      ),
    ),
  ),
  chatSource: Observable.value(
    ChatState(
      status: ChatConnectionStatus.connected,
      items: items,
      viewerCount: 83,
      broadcasterId: 'broadcaster',
      badges: const TwitchBadges({
        '': {
          'moderator': {
            '1': TwitchBadgeImage(url: _modUrl, title: 'Moderator'),
          },
        },
      }),
    ),
  ),
  interactive: interactive,
  chatFontSize: interactive ? 18 : 19,
  onSignIn: () async {},
  onSignOut: () async {},
  onSend: (_, {String? replyTo}) async =>
      throw UnsupportedError('Preview only'),
  onLoadEmotes: ({bool refresh = false}) async => [],
);
