final class ChatNotificationSettings {
  const ChatNotificationSettings({
    this.newChatters = false,
    this.raids = true,
    this.subscriptions = true,
    this.channelPointsRewards = true,
    this.powerUps = true,
    this.newFollowers = true,
  });

  final bool newChatters;
  final bool raids;
  final bool subscriptions;
  final bool channelPointsRewards;
  final bool powerUps;
  final bool newFollowers;

  ChatNotificationSettings copyWith({
    bool? newChatters,
    bool? raids,
    bool? subscriptions,
    bool? channelPointsRewards,
    bool? powerUps,
    bool? newFollowers,
  }) => ChatNotificationSettings(
    newChatters: newChatters ?? this.newChatters,
    raids: raids ?? this.raids,
    subscriptions: subscriptions ?? this.subscriptions,
    channelPointsRewards: channelPointsRewards ?? this.channelPointsRewards,
    powerUps: powerUps ?? this.powerUps,
    newFollowers: newFollowers ?? this.newFollowers,
  );

  @override
  bool operator ==(Object other) =>
      other is ChatNotificationSettings &&
      newChatters == other.newChatters &&
      raids == other.raids &&
      subscriptions == other.subscriptions &&
      channelPointsRewards == other.channelPointsRewards &&
      powerUps == other.powerUps &&
      newFollowers == other.newFollowers;

  @override
  int get hashCode => Object.hash(
    newChatters,
    raids,
    subscriptions,
    channelPointsRewards,
    powerUps,
    newFollowers,
  );
}
