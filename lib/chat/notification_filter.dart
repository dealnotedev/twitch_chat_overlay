import 'package:twitch_chat_overlay/chat/chat_item.dart';
import 'package:twitch_chat_overlay/chat/notification_settings.dart';

// Live EventSub and historical IRC notices use different type names.
const _subscriptionNotices = {
  'sub',
  'resub',
  'sub_gift',
  'community_sub_gift',
  'gift_paid_upgrade',
  'prime_paid_upgrade',
  'pay_it_forward',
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
};

/// Returns the visible part of a timeline item without changing the original.
ChatItem? filterNotification(ChatItem item, ChatNotificationSettings settings) {
  switch (item) {
    case ChatChatterArrival():
      return settings.newChatters ? item : null;
    case ChatFollow():
      return settings.newFollowers ? item : null;
    case ChatRaid():
      return settings.raids ? item : null;
    case ChatRewardRedemption():
      return settings.channelPointsRewards ? item : null;
    case ChatPowerUp():
      return settings.powerUps ? item : null;
    case ChatNotice() when !settings.raids || !settings.subscriptions:
      const prefix = 'shared_chat_';
      final type = item.noticeType.startsWith(prefix)
          ? item.noticeType.substring(prefix.length)
          : item.noticeType;
      if (type == 'raid' || type == 'unraid') {
        return settings.raids ? item : null;
      }
      if (!settings.subscriptions && _subscriptionNotices.contains(type)) {
        return item.viewerMessage;
      }
      return item;
    default:
      return item;
  }
}
