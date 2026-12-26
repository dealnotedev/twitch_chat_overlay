// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get overlaySettings => 'Налаштування';

  @override
  String get closeSettings => 'Закрити налаштування';

  @override
  String get settingsSubtitle => 'Ваш чат, ваш стиль';

  @override
  String get settingsAppearance => 'Вигляд';

  @override
  String get settingsMessages => 'Повідомлення';

  @override
  String get settingsIndicators => 'Індикатори';

  @override
  String get settingsScreenCapture => 'Захоплення екрана';

  @override
  String get captureExclusionLabel => 'Приховувати оверлей у захопленні';

  @override
  String get captureExclusionDescription =>
      'Оверлей залишається видимим для вас, але приховується в сумісних програмах запису та демонстрації екрана.';

  @override
  String get captureExclusionFailed =>
      'Windows не вдалося застосувати зміну. Попереднє налаштування залишається активним. Спробуйте ще раз.';

  @override
  String get settingsIntegrations => 'Інтеграції';

  @override
  String get settingsNotifications => 'Сповіщення';

  @override
  String get newChatterNotificationsLabel => 'Нові користувачі в чаті';

  @override
  String get newChatterAuthorizationRequired =>
      'Підключіть Twitch повторно, щоб дозволити читання списку учасників чату.';

  @override
  String get newChatterUnavailable =>
      'Не вдалося перевірити учасників чату. Повторюємо автоматично.';

  @override
  String get raidNotificationsLabel => 'Рейди';

  @override
  String get subscriptionNotificationsLabel => 'Підписки';

  @override
  String get channelPointsNotificationsLabel => 'Нагороди за бали каналу';

  @override
  String get powerUpNotificationsLabel => 'Підсилення';

  @override
  String get newFollowerNotificationsLabel => 'Нові фоловери';

  @override
  String get newFollowerAuthorizationRequired =>
      'Підключіть Twitch повторно, щоб отримувати сповіщення про нових фоловерів.';

  @override
  String get newFollowerUnavailable =>
      'Сповіщення про нових фоловерів недоступні. Вимкніть і знову ввімкніть їх, щоб повторити спробу.';

  @override
  String newFollowerArrived(String user) {
    return 'Новий фоловер — $user';
  }

  @override
  String get reconnectTwitch => 'Підключити Twitch повторно';

  @override
  String newChatterArrived(String user) {
    return '$user у чаті';
  }

  @override
  String get settingsAutosave => 'Зміни зберігаються автоматично';

  @override
  String get settingsReadMode => 'Видимі в режимі читання';

  @override
  String get viewerCountComponent => 'Лічильник глядачів';

  @override
  String get connectionIndicatorComponent => 'Індикатор підключення';

  @override
  String get viewerCountLabel => 'Глядачі';

  @override
  String get streamOffline => 'Поза ефіром';

  @override
  String get chatFontWeight => 'Насиченість';

  @override
  String get chatFontSize => 'Розмір шрифту';

  @override
  String get appTitle => 'Twitch Chat Overlay';

  @override
  String get trayConfigure => 'Налаштувати оверлей';

  @override
  String get trayUpdate => 'Перевірити оновлення…';

  @override
  String get trayShow => 'Показати оверлей';

  @override
  String get trayHide => 'Приховати оверлей';

  @override
  String get exitApp => 'Вийти';

  @override
  String get twitchChatTitle => 'ЧАТ TWITCH';

  @override
  String get layoutModeBanner =>
      'Режим налаштування · Ctrl+Shift+O — заблокувати';

  @override
  String get setupMode => 'налаштування';

  @override
  String get gifPlaybackDisabled => 'Не анімувати GIF';

  @override
  String get gifPlayCount => 'Кількість відтворень GIF';

  @override
  String get gifPlayCountUnlimited => 'Повторювати GIF без обмежень';

  @override
  String gifPlayCountValue(int count) {
    return 'Кількість відтворень: $count';
  }

  @override
  String get increaseGifPlayCount => 'Збільшити кількість відтворень GIF';

  @override
  String get decreaseGifPlayCount => 'Зменшити кількість відтворень GIF';

  @override
  String get messageLifetime => 'Час показу повідомлень';

  @override
  String get messageLifetimeUnlimited => 'Не приховувати повідомлення';

  @override
  String messageLifetimeMinutes(int minutes) {
    return '$minutes хв';
  }

  @override
  String get increaseMessageLifetime => 'Збільшити час показу';

  @override
  String get decreaseMessageLifetime => 'Зменшити час показу';

  @override
  String get contentTransparency => 'Прозорість вмісту';

  @override
  String get backgroundTransparency => 'Прозорість фону';

  @override
  String get lockOverlay => 'Заблокувати оверлей';

  @override
  String get checkingTwitchSession => 'Перевіряємо сесію Twitch…';

  @override
  String get preparingTwitchSignIn => 'Підключаємося до Twitch…';

  @override
  String get twitchDeviceInstructions =>
      'Підтвердьте цей код на twitch.tv/activate';

  @override
  String get openTwitchInBrowser => 'Відкрити Twitch у браузері';

  @override
  String get cancelTwitchSignIn => 'Скасувати вхід';

  @override
  String get connectingEventSub => 'Підключаємося до EventSub…';

  @override
  String get reconnectingChat => 'Перепідключаємо чат…';

  @override
  String get chatConnectionFailed => 'Не вдалося підключити чат';

  @override
  String get chatConnected => 'Чат підключено';

  @override
  String get noChatMessages => 'Немає недавніх повідомлень';

  @override
  String get waitingForConnection => 'Очікуємо на підключення…';

  @override
  String get reconnecting => 'перепідключення';

  @override
  String get messageRejected => 'Повідомлення відхилено';

  @override
  String get unknownError => 'Невідома помилка';

  @override
  String get connectTwitchDescription =>
      'Підключіть Twitch, щоб переглядати чат свого каналу.';

  @override
  String get signInWithTwitch => 'Увійти через Twitch';

  @override
  String get openControlsShortcut => 'Ctrl+Shift+O — відкрити керування';

  @override
  String get signOutOfTwitch => 'Вийти з Twitch';

  @override
  String get sendMessageHint => 'Напишіть щось…';

  @override
  String get send => 'Надіслати';

  @override
  String get emotes => 'Смайли';

  @override
  String get highlightedMessage => 'Важливе повідомлення';

  @override
  String get searchEmotes => 'Пошук смайлів';

  @override
  String get noEmotes => 'Немає доступних смайлів';

  @override
  String get noMatchingEmotes => 'Смайлів не знайдено';

  @override
  String get emotesLoadFailed => 'Не вдалося завантажити смайли';

  @override
  String get retry => 'Повторити';

  @override
  String get refreshEmotes => 'Оновити смайли';

  @override
  String get closeEmotes => 'Закрити смайли';

  @override
  String get messageTooLong => 'Цей смайл перевищить ліміт у 500 символів.';

  @override
  String get gifLoading => 'Завантаження GIF…';

  @override
  String get gifUnavailable => 'GIF недоступна';

  @override
  String get rewardSubscriptionFailed =>
      'Нагороди за бали каналу недоступні. Перепідключіть Twitch, щоб повторити спробу.';

  @override
  String get rewardRedemptionAction => 'бере';

  @override
  String get rewardRedemptionFor => 'за';

  @override
  String channelPointsCost(int cost) {
    String _temp0 = intl.Intl.pluralLogic(
      cost,
      locale: localeName,
      other: '$cost бала каналу',
      many: '$cost балів каналу',
      few: '$cost бали каналу',
      one: '$cost бал каналу',
    );
    return '$_temp0';
  }

  @override
  String raidFrom(String user) {
    return '$user починає рейд!';
  }

  @override
  String raidViewers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count глядача',
      many: '$count глядачів',
      few: '$count глядачі',
      one: '$count глядач',
    );
    return '$_temp0';
  }

  @override
  String sharedChatOrigin(String channel) {
    return 'зі спільного чату: $channel';
  }

  @override
  String replyContext(String user, String message) {
    return '↳ $user: $message';
  }

  @override
  String get storedSessionExpired =>
      'Сесія Twitch завершилася. Увійдіть знову.';

  @override
  String get twitchAuthorizationFailed =>
      'Не вдалося увійти в Twitch. Спробуйте ще раз.';

  @override
  String get twitchDeviceCodeExpired =>
      'Термін дії коду Twitch минув. Увійдіть знову, щоб отримати новий код.';

  @override
  String get twitchAuthorizationDenied => 'Дозвіл на вхід у Twitch відхилено.';

  @override
  String get twitchSessionStorageUnavailable =>
      'Не вдалося отримати доступ до збереженої сесії Twitch.';

  @override
  String subscriptionRevoked(String type, String status) {
    return 'Twitch вимкнув підписку $type: $status';
  }

  @override
  String get unknownEmoteOwner => 'Недоступний канал';

  @override
  String get copyMessage => 'Скопіювати';

  @override
  String get replyToMessage => 'Відповісти';

  @override
  String get deleteMessage => 'Видалити';

  @override
  String replyingTo(String user) {
    return 'Відповідь $user';
  }

  @override
  String get cancelReply => 'Скасувати відповідь';

  @override
  String get replyUnavailable =>
      'Повідомлення, на яке ви відповідали, більше недоступне. Чернетку збережено.';

  @override
  String get deleteFailed =>
      'Не вдалося видалити повідомлення. Спробуйте ще раз.';

  @override
  String get sendFailed =>
      'Не вдалося надіслати повідомлення. Чернетку збережено. Спробуйте ще раз.';

  @override
  String get sendNotAllowed => 'Twitch не дозволяє надіслати це повідомлення.';

  @override
  String get sendNetworkError =>
      'Не вдалося з’єднатися з Twitch. Чернетку збережено. Спробуйте ще раз.';

  @override
  String get sendRateLimited =>
      'Забагато запитів. Зачекайте трохи й спробуйте надіслати знову.';

  @override
  String get chatSessionChanged =>
      'Сесію чату змінено. Чернетку збережено. Спробуйте ще раз.';

  @override
  String get deleteNotAllowed => 'Twitch не дозволяє видалити це повідомлення.';

  @override
  String get messageUnavailable =>
      'Повідомлення вже видалено або термін його видалення минув.';

  @override
  String get dismiss => 'Закрити';

  @override
  String get powerUpMessageEffect => 'Стилізоване';

  @override
  String get powerUpGigantifyEmote => 'Гігантський емот';

  @override
  String get powerUpCelebration => 'Святкування';

  @override
  String bitsAmount(int amount) {
    return '$amount Bits';
  }

  @override
  String updateNoticeTitle(String version) {
    return 'Доступна версія $version';
  }

  @override
  String get updateNoticeDetail => 'Нове оновлення для вашого оверлея.';

  @override
  String get updateNoticeShortcut => 'Натисніть Ctrl+Shift+O, щоб оновити.';

  @override
  String get updateNow => 'Оновити';

  @override
  String get updateOpening => 'Відкриваємо…';

  @override
  String get updateDismiss => 'Нагадати наступного разу';

  @override
  String get updateLaunchFailed =>
      'Не вдалося відкрити апдейтер. Спробуйте ще.';
}
