# Developer guide

The Windows overlay maps Twitch EventSub events to a typed timeline and
renders it with Flutter. Both the overlay and updater keep UI state in
ViewModels backed by `ObservableValue`. See [state management](state-management.md)
for ownership, rendering, and asynchronous lifecycle rules.

- [Windows overlay](windows-overlay.md) covers window behavior, capture, settings, and rendering.
- [Twitch chat](twitch-chat.md) covers the chat session, messages, emotes, moderation, and API limitations.
- [Updater](../updater/README.md) covers the package format, installation, and rollback.
- [Preview instructions](images/README.md) cover demo image generation and asset sources.

## Run from source

Run these commands from the repository root with the Flutter Windows toolchain installed.

```powershell
flutter pub get
flutter run -d windows
```

1. Press `Ctrl+Shift+O` to unlock the overlay.
2. Select **Sign in with Twitch** and confirm the code in your browser.
   If needed, open [twitch.tv/activate](https://www.twitch.tv/activate) and enter
   the code shown in the overlay. The app joins the signed-in broadcaster's channel.
3. Drag the header to move the chat or resize it from any edge or corner.
   Select the gear to open **Chat settings** beside the chat.
4. Press `Ctrl+Shift+O` again to restore click-through mode.

Unlock the overlay to send messages or sign out. Press `Alt+F4` or select
**Exit** in the tray menu to close the app.

## Twitch OAuth configuration

The overlay uses a **Public** Twitch application. The public Client ID is in
[`lib/twitch/twitch_auth.dart`](../lib/twitch/twitch_auth.dart).
For a new registration, use `http://localhost` as the redirect URL in the
Developer Console. Device Code OAuth opens the default browser through
`open_url` and obtains and refreshes user tokens directly from Twitch.
See [session recovery](twitch-chat.md#session-recovery) for storage and retry behavior.

## Project structure

- [`windows/runner/`](../windows/runner/) — `overlay_window_policy.*` controls
  bounds, topmost enforcement, click-through, and the shortcut.
  `overlay_tray.*` implements the Win32 icon and popup menu.
- [`lib/overlay/`](../lib/overlay/) — virtual window and persisted layout.
- [`lib/platform/overlay_tray.dart`](../lib/platform/overlay_tray.dart) — localized tray labels, actions, and exit.
- [`lib/twitch/`](../lib/twitch/) — OAuth, Helix, EventSub sessions, and event mapping.
- [`lib/chat/`](../lib/chat/) — domain model, timeline mutations, and Flutter renderer.
- [`lib/l10n/`](../lib/l10n/) — English and Ukrainian ARB catalogs.
  Run `flutter gen-l10n` in the relevant app after editing a catalog.
- [`test/`](../test/) — layout, localization, EventSub mapping, and moderation tests.

## Tests and release builds

Run `flutter test` and `flutter analyze` in each app. To test tray behavior
on Windows, run [`./tool/test_native_tray.ps1`](../tool/test_native_tray.ps1)
with the Visual Studio C++ desktop workload installed. It checks menus,
keyboard actions, Explorer restarts, and cleanup using the app's icon and
Win32 menus without changing the desktop notification area.

Use `flutter build windows --release` for a standalone overlay build.
For the full distribution, run [`./tool/build_release.ps1`](../tool/build_release.ps1).
It tests and builds both apps and creates `Release.zip` for fresh installations
and `update.zip` for in-app updates. Both the installed app and the update
package require `overlay-update.json`. After committing and pushing, add
`-Publish` to publish the release on GitHub.

## Updates

Select **Check for updates…** in the tray menu to open the Windows updater.
It downloads the latest stable GitHub release, verifies the package, saves
and closes the overlay, and replaces application files with rollback support.

At startup, a background version check shows a notification between the message
list and the composer when a newer stable release is available. Press
`Ctrl+Shift+O` to select **Update** or dismiss the notification for the session.
Network errors stay silent and never delay chat startup.

Settings and Twitch sign-in remain in AppData. The overlay passes its active
language to the updater through `--locale`. The updater supports English and
Ukrainian. Incoming packages can replace overlay files, including new names.
The updater always skips its own `updater` folder.

## Next steps

- Select any channel by login instead of only the signed-in channel.
- Official cheermote images and native rendering of special messages/events.
- Additional moderation actions and channel controls.
- Production packaging/signing.
