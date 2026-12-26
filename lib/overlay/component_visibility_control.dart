import 'package:flutter/material.dart';
import 'package:twitch_chat_overlay/l10n/generated/app_localizations.dart';
import 'package:twitch_chat_overlay/overlay/compact_switch.dart';

class ComponentVisibilityControl extends StatelessWidget {
  const ComponentVisibilityControl({
    required this.showViewerCount,
    required this.showConnectionIndicator,
    required this.onShowViewerCountChanged,
    required this.onShowConnectionIndicatorChanged,
    super.key,
  });

  final bool showViewerCount;
  final bool showConnectionIndicator;
  final ValueChanged<bool> onShowViewerCountChanged;
  final ValueChanged<bool> onShowConnectionIndicatorChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        SettingSwitchRow(
          switchKey: const ValueKey('viewer-count-switch'),
          label: l10n.viewerCountComponent,
          value: showViewerCount,
          onChanged: onShowViewerCountChanged,
        ),
        SettingSwitchRow(
          switchKey: const ValueKey('connection-indicator-switch'),
          label: l10n.connectionIndicatorComponent,
          value: showConnectionIndicator,
          onChanged: onShowConnectionIndicatorChanged,
        ),
      ],
    );
  }
}
