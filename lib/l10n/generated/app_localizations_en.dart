// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get overlaySettings => 'Chat settings';

  @override
  String get closeSettings => 'Close settings';

  @override
  String get settingsSubtitle => 'Tune your overlay';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsMessages => 'Messages';

  @override
  String get settingsIndicators => 'Indicators';

  @override
  String get settingsScreenCapture => 'Screen capture';

  @override
  String get captureExclusionLabel => 'Hide overlay from capture';

  @override
  String get captureExclusionDescription =>
      'The overlay stays visible to you, but is hidden from compatible recording and screen sharing apps.';

  @override
  String get captureExclusionFailed =>
      'Windows couldn\'t apply this change. The previous setting is still active. Try again.';

  @override
  String get settingsIntegrations => 'Integrations';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get newChatterNotificationsLabel => 'New users in chat';

  @override
  String get newChatterAuthorizationRequired =>
      'Reconnect Twitch to allow reading the chat participant list.';

  @override
  String get newChatterUnavailable =>
      'Could not check chat participants. Retrying automatically.';

  @override
  String get raidNotificationsLabel => 'Raids';

  @override
  String get subscriptionNotificationsLabel => 'Subscriptions';

  @override
  String get channelPointsNotificationsLabel => 'Channel Points rewards';

  @override
  String get powerUpNotificationsLabel => 'Power-ups';

  @override
  String get newFollowerNotificationsLabel => 'New followers';

  @override
  String get newFollowerAuthorizationRequired =>
      'Reconnect Twitch to enable follower notifications.';

  @override
  String get newFollowerUnavailable =>
      'Follower notifications are unavailable. Turn this setting off and back on to retry.';

  @override
  String newFollowerArrived(String user) {
    return '$user followed the channel';
  }

  @override
  String get reconnectTwitch => 'Reconnect Twitch';

  @override
  String newChatterArrived(String user) {
    return '$user is in chat';
  }

  @override
  String get settingsAutosave => 'Changes save automatically';

  @override
  String get settingsReadMode => 'Visible in read mode';

  @override
  String get viewerCountComponent => 'Viewer count';

  @override
  String get connectionIndicatorComponent => 'Connection indicator';

  @override
  String get viewerCountLabel => 'Viewers';

  @override
  String get streamOffline => 'Offline';

  @override
  String get chatFontWeight => 'Font weight';

  @override
  String get chatFontSize => 'Chat font size';

  @override
  String get appTitle => 'Twitch Chat Overlay';

  @override
  String get trayConfigure => 'Configure overlay';

  @override
  String get trayUpdate => 'Check for updates…';

  @override
  String get trayShow => 'Show overlay';

  @override
  String get trayHide => 'Hide overlay';

  @override
  String get exitApp => 'Exit';

  @override
  String get twitchChatTitle => 'TWITCH CHAT';

  @override
  String get layoutModeBanner => 'Layout mode · Ctrl+Shift+O — lock';

  @override
  String get setupMode => 'setup';

  @override
  String get gifPlaybackDisabled => 'Do not animate GIFs';

  @override
  String get gifPlayCount => 'GIF plays';

  @override
  String get gifPlayCountUnlimited => 'Repeat GIFs indefinitely';

  @override
  String gifPlayCountValue(int count) {
    return '$count plays';
  }

  @override
  String get increaseGifPlayCount => 'Increase GIF plays';

  @override
  String get decreaseGifPlayCount => 'Decrease GIF plays';

  @override
  String get messageLifetime => 'Message lifetime';

  @override
  String get messageLifetimeUnlimited => 'Keep messages indefinitely';

  @override
  String messageLifetimeMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get increaseMessageLifetime => 'Increase message lifetime';

  @override
  String get decreaseMessageLifetime => 'Decrease message lifetime';

  @override
  String get contentTransparency => 'Content transparency';

  @override
  String get backgroundTransparency => 'Background transparency';

  @override
  String get lockOverlay => 'Lock overlay';

  @override
  String get checkingTwitchSession => 'Checking Twitch session…';

  @override
  String get preparingTwitchSignIn => 'Connecting to Twitch…';

  @override
  String get twitchDeviceInstructions =>
      'Confirm this code at twitch.tv/activate';

  @override
  String get openTwitchInBrowser => 'Open Twitch in browser';

  @override
  String get cancelTwitchSignIn => 'Cancel sign-in';

  @override
  String get connectingEventSub => 'Connecting to EventSub…';

  @override
  String get reconnectingChat => 'Reconnecting chat…';

  @override
  String get chatConnectionFailed => 'Could not connect to chat';

  @override
  String get chatConnected => 'Chat connected';

  @override
  String get noChatMessages =>
      'No recent messages.\nNew messages will appear here.';

  @override
  String get waitingForConnection => 'Waiting for connection…';

  @override
  String get reconnecting => 'reconnecting';

  @override
  String get messageRejected => 'Message was rejected';

  @override
  String get unknownError => 'Unknown error';

  @override
  String get connectTwitchDescription =>
      'Connect Twitch to view your channel chat.';

  @override
  String get signInWithTwitch => 'Sign in with Twitch';

  @override
  String get openControlsShortcut => 'Ctrl+Shift+O — open controls';

  @override
  String get signOutOfTwitch => 'Sign out of Twitch';

  @override
  String get sendMessageHint => 'Send a message…';

  @override
  String get send => 'Send';

  @override
  String get emotes => 'Emotes';

  @override
  String get highlightedMessage => 'Highlighted message';

  @override
  String get searchEmotes => 'Search emotes';

  @override
  String get noEmotes => 'No emotes available';

  @override
  String get noMatchingEmotes => 'No matching emotes';

  @override
  String get emotesLoadFailed => 'Could not load emotes';

  @override
  String get retry => 'Retry';

  @override
  String get refreshEmotes => 'Refresh emotes';

  @override
  String get closeEmotes => 'Close emotes';

  @override
  String get messageTooLong =>
      'This emote would exceed the 500-character limit.';

  @override
  String get gifLoading => 'Loading GIF…';

  @override
  String get gifUnavailable => 'GIF unavailable';

  @override
  String get rewardSubscriptionFailed =>
      'Channel Points rewards are unavailable. Reconnect Twitch to retry.';

  @override
  String get rewardRedemptionAction => 'redeems';

  @override
  String get rewardRedemptionFor => 'for';

  @override
  String channelPointsCost(int cost) {
    return '$cost Channel Points';
  }

  @override
  String raidFrom(String user) {
    return '$user is raiding!';
  }

  @override
  String raidViewers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count viewers',
      one: '1 viewer',
    );
    return '$_temp0';
  }

  @override
  String sharedChatOrigin(String channel) {
    return 'from shared chat: $channel';
  }

  @override
  String replyContext(String user, String message) {
    return '↳ $user: $message';
  }

  @override
  String get storedSessionExpired =>
      'Your Twitch session has expired. Sign in again.';

  @override
  String get twitchAuthorizationFailed =>
      'Could not sign in to Twitch. Try again.';

  @override
  String get twitchDeviceCodeExpired =>
      'This Twitch code has expired. Sign in again for a new code.';

  @override
  String get twitchAuthorizationDenied => 'Twitch sign-in was declined.';

  @override
  String get twitchSessionStorageUnavailable =>
      'Could not access your saved Twitch session.';

  @override
  String subscriptionRevoked(String type, String status) {
    return 'Twitch disabled the $type subscription: $status';
  }

  @override
  String get unknownEmoteOwner => 'Unavailable channel';

  @override
  String get copyMessage => 'Copy';

  @override
  String get replyToMessage => 'Reply';

  @override
  String get deleteMessage => 'Delete message';

  @override
  String replyingTo(String user) {
    return 'Replying to $user';
  }

  @override
  String get cancelReply => 'Cancel reply';

  @override
  String get replyUnavailable =>
      'The message you were replying to is no longer available. Your draft is saved.';

  @override
  String get deleteFailed => 'Could not delete the message. Try again.';

  @override
  String get sendFailed =>
      'Could not send the message. Your draft is saved. Try again.';

  @override
  String get sendNotAllowed => 'Twitch does not allow sending this message.';

  @override
  String get sendNetworkError =>
      'Could not reach Twitch. Your draft is saved. Try again.';

  @override
  String get sendRateLimited =>
      'Too many requests. Wait a moment and try sending again.';

  @override
  String get chatSessionChanged =>
      'The chat session changed. Your draft is saved. Try again.';

  @override
  String get deleteNotAllowed => 'Twitch does not allow deleting this message.';

  @override
  String get messageUnavailable =>
      'The message was deleted or is too old to delete.';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get powerUpMessageEffect => 'Message Effects';

  @override
  String get powerUpGigantifyEmote => 'Gigantify an Emote';

  @override
  String get powerUpCelebration => 'On-Screen Celebration';

  @override
  String bitsAmount(int amount) {
    return '$amount Bits';
  }

  @override
  String updateNoticeTitle(String version) {
    return 'Version $version is available';
  }

  @override
  String get updateNoticeDetail => 'A fresh update for your overlay.';

  @override
  String get updateNoticeShortcut => 'Press Ctrl+Shift+O to update.';

  @override
  String get updateNow => 'Update';

  @override
  String get updateOpening => 'Opening…';

  @override
  String get updateDismiss => 'Remind me next time';

  @override
  String get updateLaunchFailed => 'Couldn\'t open the updater. Try again.';
}
