import 'package:flutter/material.dart';
import 'package:twitch_chat_overlay/emotes/emote_options.dart';
import 'package:twitch_chat_overlay/overlay/compact_switch.dart';

class IntegrationsControl extends StatelessWidget {
  const IntegrationsControl({
    required this.options,
    required this.onChanged,
    super.key,
  });

  final ThirdPartyEmoteOptions options;
  final ValueChanged<ThirdPartyEmoteOptions> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SettingSwitchRow(
        switchKey: const ValueKey('integration-7tv'),
        label: '7TV',
        value: options.sevenTv,
        onChanged: (value) => onChanged(options.copyWith(sevenTv: value)),
      ),
      SettingSwitchRow(
        switchKey: const ValueKey('integration-bttv'),
        label: 'BetterTTV',
        value: options.betterTtv,
        onChanged: (value) => onChanged(options.copyWith(betterTtv: value)),
      ),
    ],
  );
}
