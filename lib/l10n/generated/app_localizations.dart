import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_uk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('uk'),
  ];

  /// No description provided for @overlaySettings.
  ///
  /// In en, this message translates to:
  /// **'Chat settings'**
  String get overlaySettings;

  /// No description provided for @closeSettings.
  ///
  /// In en, this message translates to:
  /// **'Close settings'**
  String get closeSettings;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tune your overlay'**
  String get settingsSubtitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get settingsMessages;

  /// No description provided for @settingsIndicators.
  ///
  /// In en, this message translates to:
  /// **'Indicators'**
  String get settingsIndicators;

  /// No description provided for @settingsScreenCapture.
  ///
  /// In en, this message translates to:
  /// **'Screen capture'**
  String get settingsScreenCapture;

  /// No description provided for @captureExclusionLabel.
  ///
  /// In en, this message translates to:
  /// **'Hide overlay from capture'**
  String get captureExclusionLabel;

  /// No description provided for @captureExclusionDescription.
  ///
  /// In en, this message translates to:
  /// **'The overlay stays visible to you, but is hidden from compatible recording and screen sharing apps.'**
  String get captureExclusionDescription;

  /// No description provided for @captureExclusionFailed.
  ///
  /// In en, this message translates to:
  /// **'Windows couldn\'t apply this change. The previous setting is still active. Try again.'**
  String get captureExclusionFailed;

  /// No description provided for @settingsIntegrations.
  ///
  /// In en, this message translates to:
  /// **'Integrations'**
  String get settingsIntegrations;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @newChatterNotificationsLabel.
  ///
  /// In en, this message translates to:
  /// **'New users in chat'**
  String get newChatterNotificationsLabel;

  /// No description provided for @newChatterAuthorizationRequired.
  ///
  /// In en, this message translates to:
  /// **'Reconnect Twitch to allow reading the chat participant list.'**
  String get newChatterAuthorizationRequired;

  /// No description provided for @newChatterUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not check chat participants. Retrying automatically.'**
  String get newChatterUnavailable;

  /// No description provided for @raidNotificationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Raids'**
  String get raidNotificationsLabel;

  /// No description provided for @subscriptionNotificationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get subscriptionNotificationsLabel;

  /// No description provided for @channelPointsNotificationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Channel Points rewards'**
  String get channelPointsNotificationsLabel;

  /// No description provided for @powerUpNotificationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Power-ups'**
  String get powerUpNotificationsLabel;

  /// No description provided for @newFollowerNotificationsLabel.
  ///
  /// In en, this message translates to:
  /// **'New followers'**
  String get newFollowerNotificationsLabel;

  /// No description provided for @newFollowerAuthorizationRequired.
  ///
  /// In en, this message translates to:
  /// **'Reconnect Twitch to enable follower notifications.'**
  String get newFollowerAuthorizationRequired;

  /// No description provided for @newFollowerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Follower notifications are unavailable. Turn this setting off and back on to retry.'**
  String get newFollowerUnavailable;

  /// No description provided for @newFollowerArrived.
  ///
  /// In en, this message translates to:
  /// **'{user} followed the channel'**
  String newFollowerArrived(String user);

  /// No description provided for @reconnectTwitch.
  ///
  /// In en, this message translates to:
  /// **'Reconnect Twitch'**
  String get reconnectTwitch;

  /// No description provided for @newChatterArrived.
  ///
  /// In en, this message translates to:
  /// **'{user} is in chat'**
  String newChatterArrived(String user);

  /// No description provided for @settingsAutosave.
  ///
  /// In en, this message translates to:
  /// **'Changes save automatically'**
  String get settingsAutosave;

  /// No description provided for @settingsReadMode.
  ///
  /// In en, this message translates to:
  /// **'Visible in read mode'**
  String get settingsReadMode;

  /// No description provided for @viewerCountComponent.
  ///
  /// In en, this message translates to:
  /// **'Viewer count'**
  String get viewerCountComponent;

  /// No description provided for @connectionIndicatorComponent.
  ///
  /// In en, this message translates to:
  /// **'Connection indicator'**
  String get connectionIndicatorComponent;

  /// No description provided for @viewerCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Viewers'**
  String get viewerCountLabel;

  /// No description provided for @streamOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get streamOffline;

  /// No description provided for @chatFontWeight.
  ///
  /// In en, this message translates to:
  /// **'Font weight'**
  String get chatFontWeight;

  /// No description provided for @chatFontSize.
  ///
  /// In en, this message translates to:
  /// **'Chat font size'**
  String get chatFontSize;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Twitch Chat Overlay'**
  String get appTitle;

  /// No description provided for @trayConfigure.
  ///
  /// In en, this message translates to:
  /// **'Configure overlay'**
  String get trayConfigure;

  /// No description provided for @trayUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for updates…'**
  String get trayUpdate;

  /// No description provided for @trayShow.
  ///
  /// In en, this message translates to:
  /// **'Show overlay'**
  String get trayShow;

  /// No description provided for @trayHide.
  ///
  /// In en, this message translates to:
  /// **'Hide overlay'**
  String get trayHide;

  /// No description provided for @exitApp.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exitApp;

  /// No description provided for @twitchChatTitle.
  ///
  /// In en, this message translates to:
  /// **'TWITCH CHAT'**
  String get twitchChatTitle;

  /// No description provided for @layoutModeBanner.
  ///
  /// In en, this message translates to:
  /// **'Layout mode · Ctrl+Shift+O — lock'**
  String get layoutModeBanner;

  /// No description provided for @setupMode.
  ///
  /// In en, this message translates to:
  /// **'setup'**
  String get setupMode;

  /// No description provided for @gifPlaybackDisabled.
  ///
  /// In en, this message translates to:
  /// **'Do not animate GIFs'**
  String get gifPlaybackDisabled;

  /// No description provided for @gifPlayCount.
  ///
  /// In en, this message translates to:
  /// **'GIF plays'**
  String get gifPlayCount;

  /// No description provided for @gifPlayCountUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Repeat GIFs indefinitely'**
  String get gifPlayCountUnlimited;

  /// No description provided for @gifPlayCountValue.
  ///
  /// In en, this message translates to:
  /// **'{count} plays'**
  String gifPlayCountValue(int count);

  /// No description provided for @increaseGifPlayCount.
  ///
  /// In en, this message translates to:
  /// **'Increase GIF plays'**
  String get increaseGifPlayCount;

  /// No description provided for @decreaseGifPlayCount.
  ///
  /// In en, this message translates to:
  /// **'Decrease GIF plays'**
  String get decreaseGifPlayCount;

  /// No description provided for @messageLifetime.
  ///
  /// In en, this message translates to:
  /// **'Message lifetime'**
  String get messageLifetime;

  /// No description provided for @messageLifetimeUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Keep messages indefinitely'**
  String get messageLifetimeUnlimited;

  /// No description provided for @messageLifetimeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String messageLifetimeMinutes(int minutes);

  /// No description provided for @increaseMessageLifetime.
  ///
  /// In en, this message translates to:
  /// **'Increase message lifetime'**
  String get increaseMessageLifetime;

  /// No description provided for @decreaseMessageLifetime.
  ///
  /// In en, this message translates to:
  /// **'Decrease message lifetime'**
  String get decreaseMessageLifetime;

  /// No description provided for @contentTransparency.
  ///
  /// In en, this message translates to:
  /// **'Content transparency'**
  String get contentTransparency;

  /// No description provided for @backgroundTransparency.
  ///
  /// In en, this message translates to:
  /// **'Background transparency'**
  String get backgroundTransparency;

  /// No description provided for @lockOverlay.
  ///
  /// In en, this message translates to:
  /// **'Lock overlay'**
  String get lockOverlay;

  /// No description provided for @checkingTwitchSession.
  ///
  /// In en, this message translates to:
  /// **'Checking Twitch session…'**
  String get checkingTwitchSession;

  /// No description provided for @preparingTwitchSignIn.
  ///
  /// In en, this message translates to:
  /// **'Connecting to Twitch…'**
  String get preparingTwitchSignIn;

  /// No description provided for @twitchDeviceInstructions.
  ///
  /// In en, this message translates to:
  /// **'Confirm this code at twitch.tv/activate'**
  String get twitchDeviceInstructions;

  /// No description provided for @openTwitchInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open Twitch in browser'**
  String get openTwitchInBrowser;

  /// No description provided for @cancelTwitchSignIn.
  ///
  /// In en, this message translates to:
  /// **'Cancel sign-in'**
  String get cancelTwitchSignIn;

  /// No description provided for @connectingEventSub.
  ///
  /// In en, this message translates to:
  /// **'Connecting to EventSub…'**
  String get connectingEventSub;

  /// No description provided for @reconnectingChat.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting chat…'**
  String get reconnectingChat;

  /// No description provided for @chatConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to chat'**
  String get chatConnectionFailed;

  /// No description provided for @chatConnected.
  ///
  /// In en, this message translates to:
  /// **'Chat connected'**
  String get chatConnected;

  /// No description provided for @noChatMessages.
  ///
  /// In en, this message translates to:
  /// **'No recent messages.\nNew messages will appear here.'**
  String get noChatMessages;

  /// No description provided for @waitingForConnection.
  ///
  /// In en, this message translates to:
  /// **'Waiting for connection…'**
  String get waitingForConnection;

  /// No description provided for @reconnecting.
  ///
  /// In en, this message translates to:
  /// **'reconnecting'**
  String get reconnecting;

  /// No description provided for @messageRejected.
  ///
  /// In en, this message translates to:
  /// **'Message was rejected'**
  String get messageRejected;

  /// No description provided for @unknownError.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get unknownError;

  /// No description provided for @connectTwitchDescription.
  ///
  /// In en, this message translates to:
  /// **'Connect Twitch to view your channel chat.'**
  String get connectTwitchDescription;

  /// No description provided for @signInWithTwitch.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Twitch'**
  String get signInWithTwitch;

  /// No description provided for @openControlsShortcut.
  ///
  /// In en, this message translates to:
  /// **'Ctrl+Shift+O — open controls'**
  String get openControlsShortcut;

  /// No description provided for @signOutOfTwitch.
  ///
  /// In en, this message translates to:
  /// **'Sign out of Twitch'**
  String get signOutOfTwitch;

  /// No description provided for @sendMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Send a message…'**
  String get sendMessageHint;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @emotes.
  ///
  /// In en, this message translates to:
  /// **'Emotes'**
  String get emotes;

  /// No description provided for @highlightedMessage.
  ///
  /// In en, this message translates to:
  /// **'Highlighted message'**
  String get highlightedMessage;

  /// No description provided for @searchEmotes.
  ///
  /// In en, this message translates to:
  /// **'Search emotes'**
  String get searchEmotes;

  /// No description provided for @noEmotes.
  ///
  /// In en, this message translates to:
  /// **'No emotes available'**
  String get noEmotes;

  /// No description provided for @noMatchingEmotes.
  ///
  /// In en, this message translates to:
  /// **'No matching emotes'**
  String get noMatchingEmotes;

  /// No description provided for @emotesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load emotes'**
  String get emotesLoadFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @refreshEmotes.
  ///
  /// In en, this message translates to:
  /// **'Refresh emotes'**
  String get refreshEmotes;

  /// No description provided for @closeEmotes.
  ///
  /// In en, this message translates to:
  /// **'Close emotes'**
  String get closeEmotes;

  /// No description provided for @messageTooLong.
  ///
  /// In en, this message translates to:
  /// **'This emote would exceed the 500-character limit.'**
  String get messageTooLong;

  /// No description provided for @gifLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading GIF…'**
  String get gifLoading;

  /// No description provided for @gifUnavailable.
  ///
  /// In en, this message translates to:
  /// **'GIF unavailable'**
  String get gifUnavailable;

  /// No description provided for @rewardSubscriptionFailed.
  ///
  /// In en, this message translates to:
  /// **'Channel Points rewards are unavailable. Reconnect Twitch to retry.'**
  String get rewardSubscriptionFailed;

  /// No description provided for @rewardRedemptionAction.
  ///
  /// In en, this message translates to:
  /// **'redeems'**
  String get rewardRedemptionAction;

  /// No description provided for @rewardRedemptionFor.
  ///
  /// In en, this message translates to:
  /// **'for'**
  String get rewardRedemptionFor;

  /// No description provided for @channelPointsCost.
  ///
  /// In en, this message translates to:
  /// **'{cost} Channel Points'**
  String channelPointsCost(int cost);

  /// No description provided for @raidFrom.
  ///
  /// In en, this message translates to:
  /// **'{user} is raiding!'**
  String raidFrom(String user);

  /// No description provided for @raidViewers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 viewer} other{{count} viewers}}'**
  String raidViewers(int count);

  /// No description provided for @sharedChatOrigin.
  ///
  /// In en, this message translates to:
  /// **'from shared chat: {channel}'**
  String sharedChatOrigin(String channel);

  /// No description provided for @replyContext.
  ///
  /// In en, this message translates to:
  /// **'↳ {user}: {message}'**
  String replyContext(String user, String message);

  /// No description provided for @storedSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your Twitch session has expired. Sign in again.'**
  String get storedSessionExpired;

  /// No description provided for @twitchAuthorizationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in to Twitch. Try again.'**
  String get twitchAuthorizationFailed;

  /// No description provided for @twitchDeviceCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'This Twitch code has expired. Sign in again for a new code.'**
  String get twitchDeviceCodeExpired;

  /// No description provided for @twitchAuthorizationDenied.
  ///
  /// In en, this message translates to:
  /// **'Twitch sign-in was declined.'**
  String get twitchAuthorizationDenied;

  /// No description provided for @twitchSessionStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not access your saved Twitch session.'**
  String get twitchSessionStorageUnavailable;

  /// No description provided for @subscriptionRevoked.
  ///
  /// In en, this message translates to:
  /// **'Twitch disabled the {type} subscription: {status}'**
  String subscriptionRevoked(String type, String status);

  /// No description provided for @unknownEmoteOwner.
  ///
  /// In en, this message translates to:
  /// **'Unavailable channel'**
  String get unknownEmoteOwner;

  /// No description provided for @copyMessage.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyMessage;

  /// No description provided for @replyToMessage.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get replyToMessage;

  /// No description provided for @deleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete message'**
  String get deleteMessage;

  /// No description provided for @replyingTo.
  ///
  /// In en, this message translates to:
  /// **'Replying to {user}'**
  String replyingTo(String user);

  /// No description provided for @cancelReply.
  ///
  /// In en, this message translates to:
  /// **'Cancel reply'**
  String get cancelReply;

  /// No description provided for @replyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The message you were replying to is no longer available. Your draft is saved.'**
  String get replyUnavailable;

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the message. Try again.'**
  String get deleteFailed;

  /// No description provided for @sendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the message. Your draft is saved. Try again.'**
  String get sendFailed;

  /// No description provided for @sendNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Twitch does not allow sending this message.'**
  String get sendNotAllowed;

  /// No description provided for @sendNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Could not reach Twitch. Your draft is saved. Try again.'**
  String get sendNetworkError;

  /// No description provided for @sendRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Wait a moment and try sending again.'**
  String get sendRateLimited;

  /// No description provided for @chatSessionChanged.
  ///
  /// In en, this message translates to:
  /// **'The chat session changed. Your draft is saved. Try again.'**
  String get chatSessionChanged;

  /// No description provided for @deleteNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Twitch does not allow deleting this message.'**
  String get deleteNotAllowed;

  /// No description provided for @messageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The message was deleted or is too old to delete.'**
  String get messageUnavailable;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @powerUpMessageEffect.
  ///
  /// In en, this message translates to:
  /// **'Message Effects'**
  String get powerUpMessageEffect;

  /// No description provided for @powerUpGigantifyEmote.
  ///
  /// In en, this message translates to:
  /// **'Gigantify an Emote'**
  String get powerUpGigantifyEmote;

  /// No description provided for @powerUpCelebration.
  ///
  /// In en, this message translates to:
  /// **'On-Screen Celebration'**
  String get powerUpCelebration;

  /// No description provided for @bitsAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} Bits'**
  String bitsAmount(int amount);

  /// No description provided for @updateNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available'**
  String updateNoticeTitle(String version);

  /// No description provided for @updateNoticeDetail.
  ///
  /// In en, this message translates to:
  /// **'A fresh update for your overlay.'**
  String get updateNoticeDetail;

  /// No description provided for @updateNoticeShortcut.
  ///
  /// In en, this message translates to:
  /// **'Press Ctrl+Shift+O to update.'**
  String get updateNoticeShortcut;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening…'**
  String get updateOpening;

  /// No description provided for @updateDismiss.
  ///
  /// In en, this message translates to:
  /// **'Remind me next time'**
  String get updateDismiss;

  /// No description provided for @updateLaunchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the updater. Try again.'**
  String get updateLaunchFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'uk'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'uk':
      return AppLocalizationsUk();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
