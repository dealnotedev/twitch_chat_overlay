# Twitch Chat Overlay 1.7.3

## Changes

- New followers now appear in chat. If the switch is locked, select **Reconnect Twitch** to grant access. You can keep using chat without reconnecting.
- **Notifications** lets you show or hide **New users in chat**, **Raids**, **Subscriptions**, **Channel Points rewards**, **Power-ups**, and **New followers**. **Subscriptions** includes gifted subscriptions and resubs.
- Switches update the current chat immediately. Turn a notification back on to see unexpired cards from this session in their original order. Follows keep arriving while hidden if you have granted access. Turning off **New users in chat** pauses participant checks.
- Hiding notifications keeps viewer messages, emotes and Power-up effects visible.
- Settings now use compact switches. Click or drag the switch to change a setting.
- The overlay and updater are built with Flutter 3.50.4 and use Skia on Windows.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — SHA-256 checksums for both archives.

# Twitch Chat Overlay 1.7.2

## Changes

- In click-through mode, the overlay window now covers only the chat area. This reduces graphics memory usage, especially on desktops with multiple monitors.
- Press `Ctrl+Shift+O` to unlock the overlay. The full desktop is available for moving and resizing the chat and changing settings. Locking it again restores the smaller window.
- The tray icon and its menu now use Windows APIs directly. The overlay no longer needs a separate tray library.
- The overlay and updater are built with Flutter 3.50.4 and use Skia on Windows.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — SHA-256 checksums for both archives.

# Twitch Chat Overlay 1.7.1

## Changes

- Twitch sign-in now uses a device code. The overlay opens Twitch in your browser and shows the code to confirm.
- Unlock the overlay with `Ctrl+Shift+O` to reopen the browser or cancel a pending sign-in.
- The overlay checks your Twitch session at startup and hourly while signed in.

After updating, select **Sign in with Twitch** to connect again. Your overlay settings are preserved.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — SHA-256 checksums for both archives.

# Twitch Chat Overlay 1.7.0

## Changes

- New messages appear from the top while they fit in the overlay. Once the list fills the available height, the latest messages follow the bottom edge and older messages are available by scrolling up.
- The list returns to the top when messages are removed or the overlay is resized and the remaining messages fit.
- GIF playback keeps its place when the list switches layout. The chat has 12 pixels of padding at both the top and bottom.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — SHA-256 checksums for both archives.

# Twitch Chat Overlay 1.6.1

## Changes

- Fixed the chat moving or resizing when another monitor is connected while the original monitor remains primary.
- Save chat placement relative to its selected monitor and restore it across application restarts.
- Update the transparent host window when the desktop layout or DPI changes, including monitors positioned to the left of or above the primary display.
- Temporarily show the chat on the primary display when its saved monitor is unavailable. Reconnecting the saved monitor restores its placement unless the chat was moved or resized in the meantime.

## Monitor placement

Existing layouts adopt the monitor containing most of the chat on the first launch after upgrading. If the chat is already on the wrong screen at that point, move it once to select the intended monitor. Position and size remain proportional when the selected monitor's resolution changes; minimum chat dimensions still apply.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — SHA-256 checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

## Validation

Automated tests cover monitor connection and disconnection, desktop origin changes, DPI conversion, and saved placement. Physical monitor hot-plug testing is still pending.

# Twitch Chat Overlay 1.6.0

## Changes

- Added optional new-user notifications under **Notifications → New users in chat**. The feature is off by default and works both during streams and while the channel is offline.
- Show each new participant once per broadcast or offline session. Users already present when the feature starts and users who have already interacted do not trigger arrival notices.
- Keep notification history in memory for the running app, including across Twitch reconnects. Restarting the app resets this history.
- Added a **Reconnect Twitch** button for granting the required permission, styled to match the sign-in button. Monitoring updates immediately after successful reauthorization.
- Stop participant polling and cancel pending requests when notifications are disabled.
- Exclude development `kernel_blob.bin` files from release and update packages.

Existing users may need to select **Reconnect Twitch** in the Notifications section when prompted.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.5.3

## Changes

- Simplified state management in the overlay and updater, with clearer ownership of chat, message sending and update operations.
- Reduced unnecessary interface rebuilds by separating chat content, editor feedback, connection status and download progress updates.
- Render the latest state when asynchronous notifications arrive or state sources are replaced, avoiding stale snapshots in the interface.
- Switched the Windows updater to Skia, matching the overlay's graphics backend.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

**Use Release.zip to get the updater's Skia renderer.** In-app updates preserve the existing updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.5.2

## Changes

- Fixed chat recovery after network interruptions, stalled connections and failed EventSub server migrations. Existing messages remain visible while the connection is restored.
- Reduced silent-connection detection from up to 32 seconds to 12 seconds and capped retry pauses at 5.5 seconds, helping chat reconnect sooner after the network returns.
- Refresh the viewer count immediately after reconnecting, including server migrations. Cancel stalled viewer requests and ignore late responses from previous connections or channels.
- Added deadlines and cancellation for Twitch API requests so stalled requests cannot leave chat setup waiting indefinitely.
- Handle revoked chat subscriptions explicitly: revoked authorization requires signing in again, unavailable users or subscription versions show a connection error, and optional reward failures leave ordinary chat working.
- Keep the reconnect indicator visible until the replacement connection is ready, even when the old connection is still delivering messages.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.5.1

## Changes

- Added a Screen capture section with a saved Hide overlay from capture switch. The setting is off by default and applies immediately without restarting.
- Enabled `WDA_EXCLUDEFROMCAPTURE` when the switch is on and restored normal capture with `WDA_NONE` when it is off. The saved choice is applied before the overlay's first visible frame.
- Added English and Ukrainian labels, a short explanation and an inline error when Windows rejects a change. Failed changes preserve the last confirmed state and saved preference.
- Made only the capture switch interactive, matching the 7TV and BetterTTV controls without row-wide click or ripple effects.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.5.0

## Changes

- Added optional 7TV and BetterTTV emotes in chat, message history and the emote picker, with global and joined-channel sets.
- Added an Integrations section in settings with independent, saved switches for 7TV and BetterTTV. Both integrations are off by default; changes apply immediately without reconnecting.
- Preserved native Twitch emotes, supported animated third-party emotes with the existing GIF playback setting, and added catalog caching and refresh. Unavailable images fall back to their text codes.
- Made only the integration switches interactive, removing row-wide click and ripple effects. Matched the settings list's top and bottom padding to its side padding.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.4.0

## Changes

- Added a separate settings panel beside the chat, opened with the header's gear button or Configure in the tray. Settings apply live and save automatically; the panel follows the chat's height and scrolls on smaller screens.
- Grouped typography, transparency, message lifetime, GIF playback and component visibility settings into compact sections. Refined slider alignment, spacing and value controls, and removed unnecessary icons, dividers and value tooltips.
- Unified the language, settings, lock, sign-out and send buttons with consistent sizes, rounded hover feedback and ripple animations. The language label stays white and scales to fit.
- Settings close with the gear button, close button, Escape or locking the overlay. Opening settings preserves the chat dimensions and message draft.
- Updated the tray integration for tray_manager 0.7, preserving localized actions, Show/Hide, update checks and safe resource cleanup.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.3.3

## Changes

- Reduced Windows memory usage by switching the overlay renderer from Impeller to hardware-accelerated Skia. On the tested integrated AMD GPU, the Release working set dropped from approximately 829 MiB to 211 MiB; actual usage depends on hardware and chat content.
- Documented the memory investigation and measurements.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.3.2

## Changes

- Added saved visibility settings for the viewer count and connection indicator in click-through mode.
- Made the empty-chat startup hint fade out after 20 seconds in click-through mode. The first message dismisses it immediately; reconnecting or clearing chat does not restart it.
- Fixed animated giant emotes ignoring the GIF playback limit. Playback progress is preserved across scrolling and setting changes.
- Removed hover tooltips from the message-lifetime and GIF-playback step buttons.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.3.1

## Changes

- Replaced gray secondary text with white across chat status, replies, event cards, settings and the updater.
- Added the same layered soft shadows used in chat to text and icons on transparent overlay backgrounds, including toolbar and message-action buttons.
- Moved the Send button shadow from its icon to its solid background.
- Gave settings one continuous background to remove seams between rows.
- Made update-notification icons white with shadows and increased the notification text size from 10 to 12.
- Improved contrast in the updater's version labels, status details and release notes.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

Use **Release.zip** to get the updater appearance changes as well. In-app updates preserve the existing updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.3.0

## Changes

- Added a saved chat font-size slider from **12 to 24**, in **0.25** increments, with the current value shown beside the slider.
- Added a saved font-weight slider from **300 to 900**, in **100** increments. Usernames and emphasized text retain their relative emphasis.
- Font settings apply immediately to the message list, including replies, shared-chat attribution and event cards. Setup controls, the composer and status indicators keep their existing sizes and weights.
- Bundled upright Inter Light, ExtraBold and Black for the full 300–900 weight range; removed unused italic font assets.
- Replaced the hard text outline with layered soft shadows. Default chat typography is **13.5 / 500**.
- Added English and Ukrainian settings labels and tests for sliders, persistence and typography scope.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.


# Twitch Chat Overlay 1.2.0

## Changes

- Added a saved content transparency slider in setup mode. Fade chat text, images and the window decoration while keeping setup controls visible.
- Background transparency remains separately adjustable; both settings are preserved across restarts and layout changes.
- Changed chat text to regular Inter weight while retaining the compact font size, line spacing, black outline and shadow.
- Refined GIF corners with a 4 px radius applied to the displayed image as well as its container.
- Added English and Ukrainian labels and tests for content transparency and saved preferences.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.1.4

## Changes

- Added a saved GIF playback setting beside message lifetime, with the same compact minus/plus controls and keyboard shortcuts.
- Choose **∞** (the default), **0** for a still first frame, or **1–60** complete plays.
- GIFs stop on the last frame after the selected number of plays. Scrolling or chat updates do not restart finite playback; each new message plays independently.
- Changing the setting applies to existing GIFs immediately.
- Added English and Ukrainian labels and tests for playback limits, static GIFs, scrolling and saved preferences.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.1.3

## Changes

- Removed compatibility paths for previous application and session formats.
- Twitch sessions now use one complete format, including login, scopes and expiration time, stored under a new preferences key.
- Removed the hardcoded list of files used for installations without a manifest. The updater now requires the installed application's `overlay-update.json` and uses its recorded roots.
- Standardized version parsing on `major.minor.patch` with an optional `+build` suffix.
- Updated documentation and tests for the current formats and stabilized the message fade animation test.

## Sign-in

**You will need to sign in to Twitch again after installing this release.** Previously stored credentials are not imported. Your overlay layout and language preferences are preserved.

## Downloads

- **Release.zip** — complete Windows application with the updated updater. Close the apps and extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

Use **Release.zip** to get the updater changes in this release. In-app updates preserve the existing updater folder.

# Twitch Chat Overlay 1.1.2

## Changes

- Opening the updater from the chat notification or tray now exits interactive mode first, keeping the overlay click-through while the updater is open.
- Removed the redundant **Setup** label from the interactive toolbar.
- Added more spacing around toolbar controls and settings.
- Enlarged the inline **Update** button with more internal padding and slightly larger text.
- Let settings rows size to their contents instead of using a fixed height.

## Downloads

- **Release.zip** — complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

In-app updates preserve the updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.1.1

## Overlay

- Added a compact UK/EN button in setup mode. Click it to switch the application language; the choice is saved and restored on startup.
- The tray menu updates immediately when the language changes, and the updater opens in the selected language.
- Moved the update notification inside the chat window, below the message list and above the composer.
- Replaced the large update banner with a small inline row, added comfortable padding, and allowed its height to follow text size.
- Restored normal version detection for the release build.

## Updater

- Added Markdown rendering for release notes, including headings, lists, emphasis, code blocks, quotes, tables and clickable web links.
- Made the interface more compact to give release notes substantially more space.
- Added a dedicated release-notes panel with a border, fixed header and visible scrollbar.
- Allowed reinstalling the current release or installing the latest GitHub release even when the local version is newer.
- Added explicit reinstall and downgrade button labels in English and Ukrainian.

## Downloads

- **Release.zip** — complete Windows application with the latest updater. Close the apps and extract the entire archive.
- **update.zip** — overlay-only package for in-app updates.
- **SHA256SUMS.txt** — checksums for both archives.

**To get the redesigned updater, use the full Release.zip.** In-app updates preserve the existing updater folder. Your settings and Twitch sign-in remain in AppData.

# Twitch Chat Overlay 1.1.0

## Updates

- Added a standalone Flutter updater with English and Ukrainian localization.
- The overlay checks for updates in the background at startup and shows a compact notification at the bottom when a newer stable version is available. Use **Ctrl+Shift+O** to activate the **Update** button, or dismiss the notification until the next launch.
- Added **Check for updates…** to the tray menu.
- The updater receives the overlay's language, shows release notes and download progress, and verifies the package size and SHA-256 checksum before installation.
- Chat stays active during download. Before replacing files, the updater asks the overlay to save its layout and close.
- Failed or interrupted installations can restore the previous version.
- Update packages can add or replace overlay files without a filename allowlist. The updater's own folder is always preserved.

## Overlay and chat

- Clicking the tray icon shows the overlay without changing its interaction mode. The tray displays a single **Show** or **Hide** action based on current visibility.
- The global shortcut always shows the overlay before toggling setup mode.
- Recent chat history loads on startup and reconnection, with duplicate messages removed and message lifetime settings respected.
- Added optional message lifetime from 1 to 60 minutes with fade-out; unlimited history uses the infinity symbol.
- Added a viewer count beside the connection indicator.
- Broadcaster mentions and reply names are highlighted and underlined.
- The signed-in chat toolbar stays hidden in click-through mode, leaving more room for messages.
- Improved Bits labels and payment receipts for Twitch Power-ups.

## Downloads

- **Release.zip** — the complete Windows application, including the updater. Extract the entire archive.
- **update.zip** — the package used by the updater.
- **SHA256SUMS.txt** — checksums for both archives.

**Upgrading from 1.0.1:** close the overlay and install the full **Release.zip** once to obtain the updater. Future releases can be installed from the overlay. Your saved settings and Twitch sign-in remain in AppData.
