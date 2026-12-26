<div align="center">

<img src="windows/runner/resources/app_icon.png" width="80" alt="Twitch Chat Overlay icon">

# Twitch Chat Overlay

**Your chat. In the game.**

A native Windows overlay that keeps your Twitch community close while you play.

**Windows** &nbsp; / &nbsp; **Flutter + Skia** &nbsp; / &nbsp; **English & Ukrainian**

[Quick start](#run) &nbsp; · &nbsp; [Preview](#preview) &nbsp; · &nbsp; [Features](#implemented) &nbsp; · &nbsp; [Updates](#updates)

</div>

## Preview

![Twitch chat over a decorated night landscape, with colorful usernames, Twitch emotes, a reply, a broadcaster mention, and the live viewer count.](docs/images/chat-overlay.png)

<table>
<tr>
<td width="33%" valign="top">

**Stay in play**

Transparent, always-on-top chat with click-through controls. Press **Ctrl+Shift+O**
to move, resize, or interact.

</td>
<td width="33%" valign="top">

**Keep the personality**

Colorful names, Twitch emotes, replies, broadcaster mentions, subscriptions,
Channel Points, and raids.

</td>
<td width="33%" valign="top">

**Make it yours**

Adjust opacity, text size and weight, message lifetime, and optional 7TV and
BetterTTV emotes. Settings save automatically.

</td>
</tr>
</table>

![A close-up of the Flutter chat UI showing a subscription, a highlighted broadcaster mention, a Hydrate Channel Points redemption, an incoming raid, and the message composer.](docs/images/chat-highlights.png)

<p align="center"><sub>Actual Flutter chat widgets with an illustrative English conversation.
The landscape and surrounding presentation are decorative; names, messages, and counts are demo data.</sub></p>

<details>
<summary>How these previews are made</summary>

Both images render the application's chat widgets with local fixtures and bundled
fonts. No Twitch account or live connection is needed. To regenerate them, run:

```powershell
flutter test tool/readme_previews.dart
```

See [preview assets](docs/images/README.md) for source attribution and rendering details.

</details>

## About

Native Flutter Twitch chat rendered over Windows games. It does not use a
WebView: EventSub events are mapped to a typed timeline and rendered by Flutter.

UI state lives in ViewModels backed by `ObservableValue`, shared with the updater.
See [state management](docs/state-management.md) for ownership, rendering,
and asynchronous lifecycle rules.

The Windows runner explicitly uses Skia. On the tested integrated AMD GPU,
Impeller used substantially more shared GPU memory (system RAM): switching a
Release build to Skia reduced the process working set from about 829 MiB to
210 MiB. See [memory investigation](docs/memory-investigation.md) for the
measurements and their limitations. Use `flutter build windows --release` for
normal use; Debug builds also retain the development runtime and tooling.

## Implemented

- A single transparent Win32 window fits the saved chat frame in click-through
  mode. The Flutter rendering surface shrinks with it, even when the desktop
  spans multiple monitors. Unlocking expands the window across the virtual
  desktop so you can move and resize the chat or open settings as before.
- Optional **Screen capture → Hide overlay from capture** setting. It is off
  by default, applies immediately and saves automatically. The saved setting is
  restored before the host's first visible frame. Enabling it uses
  `WDA_EXCLUDEFROMCAPTURE`; disabling it uses `WDA_NONE`. If Windows rejects a
  change, the previous setting stays active and the panel shows an inline error.
  Windows 10 version 2004 or newer is required for exclusion from supported
  Windows capture APIs; older versions behave as `WDA_MONITOR`.
  See [Microsoft's display affinity documentation](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwindowdisplayaffinity).
- `HWND_TOPMOST` with native one-second topmost enforcement.
- Topmost protection through `WM_WINDOWPOSCHANGING`.
- Non-activating click-through mode.
- Global `Ctrl+Shift+O` shortcut to show the overlay and toggle controls.
- Windows notification area icon and context menu. Click the icon to show
  the overlay without changing interaction mode. Right-click to show or hide
  the overlay, configure it, check for updates, or save the layout and exit.
  Hiding keeps chat connected. Configure and the global shortcut both show the
  overlay again. The runner restores the icon after Explorer restarts and
  removes it on exit.
- Movable and resizable virtual chat window with eight resize handles.
- A gear button in the interactive chat header opens a separate settings panel
  beside the chat. The tray's Configure action opens the same panel. Appearance,
  message behavior and read-mode indicators update live and save automatically.
  Close with the gear, the close button or Escape; locking also closes the panel.
  The hotkey toggles interaction without opening settings. The panel scrolls on
  small screens and never changes the saved chat dimensions.
- Layout saved relative to its monitor across restarts and display resolutions.
  Connecting another screen preserves the chat's position and size on its chosen
  monitor, including screens added left of or above the primary. If that monitor
  is disconnected, the chat falls back to the primary and returns when reconnected.
  Existing layouts adopt their current monitor on first launch after upgrading.
- Twitch Device Code OAuth opened in the default browser with `open_url`.
- Twitch credentials stored as `twitch_oauth_device` JSON in `SharedPreferences`.
- EventSub WebSocket with keepalive, deduplication, reconnect URL, and backoff.
- Message sending through the Helix Chat API.
- Compact Twitch-style composer with sender-specific Twitch emotes, 7TV/BetterTTV
  search and cursor insertion.
- Session timeline without a message-count cap, with moderation mutations.
- Optional message lifetime from 1 to 60 minutes with a smooth fade-out.
  The default is unlimited ("∞"), selected one step below 1 minute.
  Setup mode provides compact minus/plus controls and saves the setting.
- Flutter `gen_l10n` localization for English and Ukrainian. In setup mode,
  click the small UK/EN button to cycle the app language; the selection is saved
  in SharedPreferences and restored on startup, including the tray menu.
- Saved chat typography controls: font size 12–24 in 0.25 increments and weight
  300–900 in 100 increments, with live values. Text within the message list scales
  proportionally; controls, the composer and status indicators are unchanged.
- Bundled Inter 4.1 fonts for all app text (300–900, upright),
  available offline without installing fonts in Windows.

The native renderer supports text, mentions, Twitch emotes (static and
animated), GIF fragments, replies, official Twitch badges, and shared-chat origin.
Messages addressing the broadcaster use a soft purple gradient, an opaque left
accent and a compact @ marker. Broadcaster mentions and the broadcaster name in reply context are brighter,
bold and underlined.
Detection uses Twitch user IDs for mentions and replies, with case-insensitive
@login matching for plain text; longer usernames and self-mentions do not trigger
it. The accent stays visible at zero background opacity, and Channel Points and
Power-up styling is retained. History has no item-count limit within the current
session; the optional lifetime still controls fading. On startup and rejoining,
available channel history is restored through
[Recent Messages](https://recent-messages.robotty.de/). The request starts after
live chat subscriptions are established and runs without blocking incoming chat.
Original message timestamps control expiration: already-expired history never
appears, and remaining lifetime is not reset by restarting. Unlimited lifetime
shows all history returned by the service, within its own retention limits.

History is merged chronologically and deduplicated by Twitch message ID, with
live EventSub content taking precedence. Moderation received while connecting or
loading is replayed over history so deleted messages are not restored. Responses
from a session that has been left are ignored. A missing history, excluded channel,
timeout or service outage leaves live chat working normally; loading is attempted
once per channel join. The service may have no history on a channel's first request.
Only the public channel login is sent to Recent Messages, never OAuth credentials.
IRC history preserves text, static Twitch emotes, badges, replies and supplied
subscription notices; richer EventSub-only fragments and payment receipts cannot
be reconstructed from it. 7TV and BetterTTV codes are resolved for both history
and live messages using the current channel's catalog.

Global and channel badge catalogs are loaded through Helix using the existing
OAuth token (no extra scopes). Channel images override global versions by
`set_id` + `id`; Shared Chat uses the source channel's badges. Catalogs are cached
until leaving/rejoining, images use `CachedNetworkImage`, and failed catalog
requests retry on subsequent events after 30 seconds without interrupting chat.
Unknown or unavailable badge images are omitted instead of replaced with icons.
Twitch GIF fragments from the July 2026 update accept both `gif_id` and `id`.
GIFs animate in separate blocks up to 240×160, preserve their aspect ratio and
use Twitch's full supplied URL unchanged. Loading/error labels are localized;
surrounding text stays in order. No extra OAuth scopes are required for viewing.
Setup mode includes a saved GIF playback count: ∞ (default), 0 for a still first
frame, or 1–60 complete plays. Finite playback stops on the last frame and does
not restart when scrolling or receiving chat updates. New messages play independently.
Messages marked `power_ups_gigantified_emote` display their last emote occurrence
in a separate block below the message, up to 112×112 and constrained to chat width.
Gigantified emotes and Message Effects show a purple diamond, the effect name
and a Bits currency label. Confirmed Power-up payments (including On-Screen
Celebration) appear as compact viewer/effect/amount receipts from
`channel.bits.use`; celebrations also show their emote when supplied.
The receipt does not repeat chat text. Twitch does not provide a chat message ID
on Bits events, so receipts remain separate rather than guessing which message
to attach a price to. A currency label alone does not claim a payment or price
(for example, broadcasters can use effects for free).
OAuth requests `bits:read` for payment receipts. EventSub delivery IDs deduplicate
receipts.
Other emotes remain inline at 28×28. Giant emotes use Twitch's 3.0 CDN variant,
including the animated format when available, and reserve space while loading.
Channel Points highlighted messages (`channel_points_highlighted`) have a purple
outline, a stronger left accent and a localized Highlighted message heading.
Their background follows overlay opacity; the label, border and message remain
visible. Reply context, badges, emotes and Shared Chat attribution are retained.
System notices cover subscriptions, resubscriptions,
gifts, announcements, raids, and other `channel.chat.notification` events.
Message deletion, user-message clearing, and full chat clearing are applied to
the timeline.

Custom Channel Points redemptions appear as a compact inline sentence with
the viewer's latest known chat color (bold white when unavailable), a bold
reward title and a painted Channel Points icon beside the price. Redemption input
is omitted from the card; its separate chat message retains the text and deletion
actions.
The sentence wraps to the overlay width and follows the chat text size.
Redemption IDs prevent repeated deliveries from adding duplicate messages.
Raids and Shared Chat raids have dedicated cards with the raider's Twitch
avatar, name, viewer count and shared origin, using the existing chat notification
subscription without subscribing to a second raid event stream.

OAuth sign-in requests the broadcaster's `channel:read:redemptions` scope.
If the reward event subscription fails, normal chat remains connected and a notice explains that
rewards are unavailable. Rewards from other Shared Chat channels are not read
with the signed-in broadcaster's token.


In locked mode, the viewer count appears beside the connection indicator in one
compact row at the top right. Helix Get Streams is queried immediately on joining
and every minute, and refreshed immediately after reconnecting (including server
migration). Reconnection cancels an older viewer request and ignores its late
response. Offline channels show a localized Offline label, and unavailable counts
show a dash. Polling stops and pending viewer requests are cancelled on sign-out.

The optional **Notifications → New users in chat** setting is off by default.
It polls Helix Get Chatters every 30 seconds, loading every page, whether the
channel is live or offline. Get Streams only identifies the notification context;
an empty stream response must never prevent fetching chat participants.
Arrival cards show only the participant's name and the localized “in chat” text.
The first complete snapshot on startup or enabling is silent. Later checks give
each new participant one local chat card per broadcast, unless they have already sent a message,
triggered a chat notice, redeemed Channel Points, or used Bits in events received
by the app. Existing EventSub messages only suppress these cards; they never
trigger arrivals. Recent message history from the current broadcast also counts
as activity. Activity that predates the app and is absent from its loaded history
cannot be inferred from Twitch's participant list.

Suppression IDs stay in memory by broadcaster and Twitch stream ID, surviving
reconnects within the running app. Nothing is saved to disk; restarting the app
resets this history. Each new broadcast establishes a silent baseline. Offline
chat uses a separate in-memory session, without overwriting live broadcast
history. Switching between live and offline establishes a new silent baseline.
Polling stops when disabled or signed out. Failed or
incomplete snapshots do not announce users or clear the baseline. Twitch updates
the participant list with a delay, so arrival cards do not represent exact join
times. Reading chatters requires `moderator:read:chatters`; existing accounts may
need **Reconnect Twitch** in the Notifications section to grant it.

### Composer and sender emotes

The logout button stays left of the input and Send stays right; the emote button
is inside the input. Enter sends and Shift+Enter adds a line. The picker opens
above the composer inside the overlay frame, supports search and refresh, and
inserts the emote code at the current selection with a 500-character limit.

Emotes come from Helix `GET /chat/emotes/user`, following every pagination cursor
with the authenticated sender's user ID and the current broadcaster ID. The app
does not substitute the channel's full emote catalog for the sender's access.
The emote list and owner names are cached in memory for the current sender and
channel. Reopening the picker reuses the list; Refresh reloads it explicitly.
Concurrent opens share one load, and failed loads can be retried. The list is
grouped by owner, with one alphabetical grid per owner and no category subtitles.
Owner names are resolved through batched Helix Get Users requests. Group counts,
hover tooltips and automatic app-wide scrollbars are hidden. The emote picker
has its own thin, rounded 6px scrollbar with a 48px minimum thumb length that stays visible while the list is scrollable. Static previews are
preferred where available; animated-only emotes are also supported.

OAuth sign-in requests `user:read:emotes`. Loading errors have a retry action and do not prevent typing or sending ordinary messages.

### Optional 7TV and BetterTTV emotes

Both providers are off by default, including existing installations without
saved integration preferences. Open chat settings and use the **Integrations**
section to enable 7TV and BetterTTV independently. Changes save automatically
and apply to visible messages and the open emote picker without reconnecting.
Disabling a provider immediately restores its emote codes to text; delayed API
responses cannot restore disabled entries. Re-enabling may reuse cached sets.

Preferences are stored alongside the overlay settings in SharedPreferences.
`main.dart` supplies the saved `ThirdPartyEmoteOptions` and a separate
`ThirdPartyEmotes` HTTP client to the chat session; there are no integration
build flags. Disabled providers issue no new catalog requests and contribute
no images or picker entries. Twitch authentication headers are never used for
third-party requests.

Enabled global and channel sets load in parallel on joining or enabling an
integration, without blocking EventSub.
BTTV includes both owned and shared channel emotes; 7TV uses each set's alias and
selects a supported image variant from the supplied CDN files. Channel names
override globals, with 7TV taking precedence over BTTV within the same scope.
Native Twitch fragments always retain their identity, including Giant Emotes.
The picker groups entries under Twitch owners, 7TV and BetterTTV; selecting an
entry inserts its code into the normal Twitch message composer.

Matching is case-sensitive and only replaces whole whitespace-delimited tokens
in plain text fragments. Original messages remain unchanged for replies and
moderation. Loading or refreshing the catalog updates already visible messages,
including history. Third-party images preserve their proportions at 28 pixels
high, bounded by the message width and a 140-pixel maximum. Animations follow the
existing GIF playback setting; image failures fall back to the original code.

Catalog metadata is cached for 30 minutes and checked once per minute while
connected. Failed requests preserve the last good set and back off for 30 seconds;
a missing channel account is an empty set. The picker's refresh button forces
catalog reloading. Responses from a departed session cannot replace the active
catalog. Image files use the existing disk cache.

This first version uses the joined channel's sets, including for Shared Chat
messages. Source-channel sets, personal emotes, zero-width/modifier composition,
cosmetics and provider event streams are not implemented. Modifier emotes remain
text and are omitted from the picker until composition is supported.

### Reply and delete actions

In setup mode, hover a message (or focus its actions with the keyboard) to reveal
Reply and Delete. The buttons float over the message, preserving its width and
line wrapping when setup mode changes. Reply shows a cancellable author/quote preview above the input
and sends Twitch's `reply_parent_message_id`. Escape closes the emote picker
first, then cancels a reply. Drafts survive failed sends and cancelled replies;
a newer draft/reply is retained when an earlier send completes.

The current app connects to the signed-in broadcaster's own channel. Delete is
available for eligible viewer messages there and calls Helix with an explicit
message ID; it never clears the whole room. Twitch does not allow deleting the
broadcaster's or other moderators' messages, or messages older than six hours.
Only successful deletion removes a message locally; EventSub also synchronizes
moderation from Twitch. Missing/replaced reply targets are cleared from the
composer without clearing its draft.

OAuth sign-in also requests `moderator:manage:chat_messages` for message deletion.

### Session recovery

The overlay validates the access token at startup and hourly while signed in.
Validation refreshes rejected access tokens before requesting login.
Helix retries a request once after a 401, sharing one refresh across concurrent
requests and persisting the replacement pair before validating it. Public Twitch
refresh tokens are single-use. Network
failures, rate limits and server outages retain the account and retry through
the existing reconnect loop. Signing out invalidates pending refresh work.
WebSocket handshakes, welcome messages and subscription setup have separate
deadlines. A stalled connection is closed and retried, including a failed server
migration, while existing messages remain visible. Incoming messages during a
migration do not clear the reconnect indicator. EventSub keepalive timeouts close
the underlying socket; only Pong replies are sent to the EventSub server. New
connections request Twitch's minimum 10-second keepalive interval, with a
2-second watchdog margin. Retry pauses grow from 1 second to a maximum of
5 seconds plus up to 0.5 seconds of jitter; recovery still requires a successful
WebSocket handshake and chat subscription requests.
Revoked authorization requires signing in again. Removed users or unsupported
chat subscription versions show a connection failure instead of a connected
indicator; an unavailable optional rewards subscription leaves ordinary chat
working. Helix requests have network and overall deadlines and cancel on timeout.
Device Code sessions store the access and refresh tokens, client and user IDs,
login, scopes, and expiration time as JSON in `twitch_oauth_device`. The previous
`twitch_oauth` entry is left in place. The first Device Code sign-in starts a
fresh session.

### Differences from Twitch web chat

- Cheermotes currently render as colored text, without Twitch Bits animations.
- Sub-only messages, user introductions and Power-ups retain a generic
  highlight; message effects are not implemented.
- Announcements and other notices use a common card rather than Twitch's
  individual layouts/colors. Watch streaks, modiversaries, charity donations and
  Shared Chat notices display their supplied system text.
- Pinned messages, polls, predictions, Hype Train, goals and shoutout cards
  are not implemented. These require separate events/API handling.
- AutoMod held-message queues, suspicious-user/moderator notices, chat mode
  updates and whispers are not subscribed to or rendered.
- Reply context and a reply composer are supported; thread navigation is not implemented.
- Previous chat history depends on Recent Messages availability; third-party
  emote availability reflects the current catalog rather than historical sets.

## Updates

The separate Flutter Windows updater opens from **Перевірити оновлення…** in the
tray. It downloads the latest stable GitHub release, verifies the package, saves
and closes the overlay, and replaces application files with rollback support.
At startup, a background version check shows a compact notification inside the chat,
below the message list and above the composer, when a newer
stable update is available. Press Ctrl+Shift+O to use its Update button or dismiss
it for the session. Network errors stay silent and never delay chat startup.
Settings and Twitch sign-in remain in AppData. The updater supports Ukrainian and
English and receives the overlay's active locale through `--locale`.
Incoming packages may overwrite any overlay
files, including new names. The `updater` folder is always skipped.

Run `./tool/build_release.ps1` to test and build both applications and create
`Release.zip` (full distribution) and `update.zip` (updates). After committing
and pushing, add `-Publish` to publish the release on GitHub. Both the installed
application and update package require `overlay-update.json`.

Run `./tool/test_native_tray.ps1` on Windows with the Visual Studio C++ desktop
workload to check the tray menu, keyboard actions, Explorer restart handling
and cleanup. The test uses the app's icon and Win32 menus without changing
the desktop notification area.

See [updater/README.md](updater/README.md) for the package contract and development
instructions.

## Run

```powershell
flutter pub get
flutter run -d windows
```

1. Press `Ctrl+Shift+O` to make the overlay interactive.
2. Select **Sign in with Twitch** and confirm the displayed code in the browser.
   If needed, open `twitch.tv/activate` and enter the code shown in the overlay.
3. Drag the header or resize the window from any edge or corner. Open the gear
   button in the header to adjust settings in the panel beside the chat.
   The background transparency slider adjusts backgrounds from 0% to 100%
   without fading text or Twitch images. The content transparency slider fades
   chat and window decoration while keeping setup controls visible.
   Both values are saved when you release their sliders.
4. Press `Ctrl+Shift+O` again to restore click-through mode.

Once signed in, click-through mode hides the header so chat fills the frame.
A green dot in the top-right corner shows the active connection; connection
problems show a compact status label. During the first 20 seconds after launch,
connected chats without messages show an empty-chat hint in click-through mode,
which then fades out over 0.5 seconds. The first message dismisses it immediately;
message expiration, clearing the chat, reconnecting, or toggling setup mode never
restarts this countdown. Setup mode always shows the hint when connected chat is
empty, along with its header and controls. Returning to click-through mode hides
the hint again if its startup countdown has ended or a message has dismissed it.
`Ctrl+Shift+O` remains available after the hint disappears.

The current milestone connects to the signed-in user's channel. The composer
and Twitch sign-out action are available in setup mode. `Alt+F4` or the tray
menu's **Вийти** command closes the app.

## Twitch OAuth configuration

The Windows overlay uses a Twitch application of type **Public**. The public
Client ID is configured in `lib/twitch/twitch_auth.dart`. Device Code OAuth
obtains and refreshes user tokens directly from Twitch. For a new registration,
use `http://localhost` as the redirect URL in the Developer Console.

## Structure

- `windows/runner/overlay_window_policy.*` — native window bounds, topmost policy,
  one-second timer, click-through, and global shortcut.
- `lib/overlay/` — virtual window and persisted layout.
- `lib/platform/overlay_tray.dart` — localized tray labels, actions and exit.
- `windows/runner/overlay_tray.*` — Win32 notification icon and popup menu.
- `lib/twitch/` — OAuth, Helix, EventSub session, and event mapping.
- `lib/chat/` — domain model, timeline mutations, and Flutter renderer.
- `lib/l10n/` — English and Ukrainian ARB catalogs.
- `test/` — layout, localization, and EventSub mapping/moderation tests.

## Next steps

- Select any channel by login instead of only the signed-in channel.
- Official cheermote images and native rendering of special messages/events.
- Additional moderation actions and channel controls.
- Production packaging/signing.
