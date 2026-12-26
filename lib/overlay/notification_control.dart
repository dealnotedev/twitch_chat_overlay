import 'package:flutter/material.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/overlay/compact_switch.dart';
import 'package:twitch_chat_overlay/widgets/twitch_auth_button.dart';

class NotificationControl extends StatelessWidget {
  const NotificationControl({
    required this.switchKey,
    required this.label,
    required this.value,
    required this.onChanged,
    this.issueText,
    this.onReconnect,
    super.key,
  });

  final Key switchKey;
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? issueText;
  final VoidCallback? onReconnect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingSwitchRow(
            switchKey: switchKey,
            label: label,
            value: value,
            onChanged: onChanged,
            showLock: onChanged == null,
          ),
          if (issueText case final issue?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  issue,
                  style: TextStyle(
                    fontSize: 11,
                    color: onChanged == null
                        ? const Color(0xFFAAA2B6)
                        : const Color(0xFFFFB4AB),
                  ),
                ),
              ),
            ),
          if (onReconnect case final reconnect?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TwitchAuthButton(
                  onPressed: reconnect,
                  label: l10n.reconnectTwitch,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
