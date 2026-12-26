# Twitch chat

The overlay connects to the signed-in broadcaster's channel. It receives live
events through an EventSub WebSocket and sends messages through the Helix Chat
API. Flutter renders the timeline directly without a WebView.

[Chat highlights preview](images/chat-highlights.png) · [Preview sources and fixtures](images/README.md)

## Messages and mentions

The native renderer supports text, mentions, Twitch emotes (static and
animated), GIF fragments, replies, official Twitch badges, and shared-chat
origin. Messages addressing the broadcaster use a soft purple gradient, an
opaque left accent and a compact `@` marker. Broadcaster mentions and the
broadcaster name in reply context are brighter, bold and underlined. Detection
uses Twitch user IDs for mentions and replies, with case-insensitive `@login`
matching for plain text. Longer usernames and self-mentions do not trigger it.
The accent stays visible at zero background opacity, and Channel Points and
Power-up styling is retained.

## Chat history

The session timeline has no message-count limit. The optional
[message lifetime](windows-overlay.md#chat-settings) controls fading. On startup
and rejoining, the overlay restores available history through
[Recent Messages](https://recent-messages.robotty.de/). The request starts after live
chat subscriptions are established and runs without blocking incoming chat. The
original timestamp determines when each message expires. The overlay skips
expired messages and preserves the remaining lifetime across restarts. Unlimited
lifetime shows all history returned by the service, within its own retention
limits.

History is merged chronologically and deduplicated by Twitch message ID, with
live EventSub content taking precedence. Moderation received while connecting or
loading is replayed over history so deleted messages are not restored. Responses
from a session that has been left are ignored. A missing history, excluded
channel, timeout or service outage leaves live chat working normally. Loading is
attempted once per channel join. The service may have no history on a channel's
first request. Only the public channel login is sent to Recent Messages, never
OAuth credentials.

IRC history preserves text, static Twitch emotes, badges,
replies and supplied subscription notices. Richer EventSub-only fragments and
payment receipts cannot be reconstructed from it. 7TV and BetterTTV codes are
resolved for both history and live messages using the current channel's catalog.

## Badges and GIFs

Global and channel badge catalogs are loaded through Helix using the existing
OAuth token (no extra scopes). Channel images override global versions by
`set_id` + `id`. Shared Chat uses the source channel's badges. Catalogs are
cached until leaving/rejoining, images use `CachedNetworkImage`, and failed
catalog requests retry on subsequent events after 30 seconds without
interrupting chat. Unknown or unavailable badge images are omitted instead of
replaced with icons.

Twitch GIF fragments from the July 2026 update accept both `gif_id` and `id`.
GIFs animate in separate blocks up to 240×160, preserve their aspect ratio and
use Twitch's full supplied URL unchanged. Loading/error labels are localized.
Surrounding text stays in order. No extra OAuth scopes are required for viewing.

The **GIF plays** setting saves the playback count. Choose ∞ (default) for
looping, 0 for a still first frame, or 1–60 complete plays. Finite playback
stops on the last frame and does not restart when scrolling or receiving chat
updates. New messages play independently.

## Giant emotes and Power-ups

Messages marked `power_ups_gigantified_emote` display their last emote
occurrence in a separate block below the message, up to 112×112 and constrained
to chat width. Other emotes remain inline at 28×28. Giant emotes use Twitch's
3.0 CDN variant, including the animated format when available, and reserve space
while loading.

Gigantified emotes and Message Effects show a purple diamond, the effect name
and a Bits currency label. Confirmed Power-up payments (including On-Screen
Celebration) appear as compact viewer/effect/amount receipts from
`channel.bits.use`. Celebrations also show their emote when supplied. Receipts
omit chat text. Twitch supplies no chat message ID on Bits events, so receipts
remain separate from chat messages. A currency label alone does not claim a
payment or price (for example, broadcasters can use effects for free). OAuth
requests `bits:read` for payment receipts. EventSub delivery IDs deduplicate
receipts.

## Channel Points, raids, and notices

Channel Points highlighted messages (`channel_points_highlighted`) have a purple
outline, a stronger left accent and a localized **Highlighted message** heading.
Their background follows overlay opacity. The label, border and message remain
visible. Reply context, badges, emotes and Shared Chat attribution are retained.

Custom Channel Points redemptions appear as a compact inline sentence with the
viewer's latest known chat color (bold white when unavailable), a bold reward
title and a painted Channel Points icon beside the price. Redemption input is
omitted from the card. Its separate chat message retains the text and deletion
actions. The sentence wraps to the overlay width and follows the chat text size.
Redemption IDs prevent repeated deliveries from adding duplicate messages.

OAuth sign-in requests the broadcaster's `channel:read:redemptions` scope. If
the reward event subscription fails, normal chat remains connected and a notice
explains that rewards are unavailable. Rewards from other Shared Chat channels
are not read with the signed-in broadcaster's token.

System notices cover subscriptions, resubscriptions, gifts, announcements,
raids, and other `channel.chat.notification` events. Raids and Shared Chat raids
have dedicated cards with the raider's Twitch avatar, name, viewer count and
shared origin, using the existing chat notification subscription without
subscribing to a second raid event stream.

## Notification settings

The overlay keeps received events in memory for the current chat session.
Changing a switch immediately hides or restores matching cards in their
original positions, including cards from restored chat history. Hidden cards
still expire according to **Message lifetime**. Deleted and expired items
stay hidden. The overlay saves the switches between sessions.

These four switches default to on and leave the EventSub connection unchanged.

- **Raids** includes raids from Shared Chat.
- **Subscriptions** includes new subscriptions, resubscriptions and gifts.
  Hiding a notice keeps the viewer's own text and emotes in chat.
- **Channel Points rewards** controls custom reward cards. Chat messages
  with redemption input and highlighted messages remain visible.
- **Power-ups** controls payment receipts, including On-Screen Celebration.
  Chat messages, message effects, giant emotes and Cheers remain visible.

**New followers** also keeps receiving events while hidden if the account
has granted access. **New users in chat** stops polling when switched off.

## Viewer count

In locked mode, the viewer count appears beside the connection indicator in one
compact row at the top right. Helix Get Streams is queried immediately on
joining and every minute, and refreshed immediately after reconnecting
(including server migration). Reconnection cancels an older viewer request and
ignores its late response. Offline channels show a localized **Offline** label,
and unavailable counts show a dash. Polling stops and pending viewer requests
are cancelled on sign-out.

## New followers

**Notifications → New followers** shows a local heart card when someone
follows the signed-in broadcaster. The name uses the viewer's last known chat
color or white. Cards follow the chat font and **Message lifetime** settings.
The overlay never posts a message to Twitch or imports past follows.

The switch defaults to on for accounts with `moderator:read:followers`.
Existing sessions keep working without this permission. The switch appears
off and locked until the user selects **Reconnect Twitch** and grants access.
The overlay preserves the saved preference while access is missing. Cancelling
or declining a reconnect keeps the previous session if it is still valid.

With access, the overlay subscribes to
[`channel.follow` version 2](https://dev.twitch.tv/docs/eventsub/reference/channel#channel-follow)
on the chat WebSocket even if the switch is off. Turning the switch back on
reveals follows received during the session that are still within their lifetime.
Server migrations inherit the subscription. A new connection recreates it
when authorized. Duplicate deliveries are ignored. A failed follow subscription
leaves chat connected. With notifications enabled, the switch shows a
message explaining how to retry.

## New users in chat

The optional **Notifications → New users in chat** setting is off by default. It
polls Helix Get Chatters every 30 seconds, loading every page, whether the
channel is live or offline. Get Streams only identifies the notification
context. An empty stream response must never prevent fetching chat participants.
Arrival cards show only the participant's name and the localized “in chat” text.

The first complete snapshot on startup or enabling is silent. Later checks give
each new participant one local chat card per broadcast, unless they have already
sent a message, triggered a chat notice, redeemed Channel Points, or used Bits
in events received by the app. Existing EventSub messages only suppress these
cards. They never trigger arrivals. Recent message history from the current
broadcast also counts as activity. Activity that predates the app and is absent
from its loaded history cannot be inferred from Twitch's participant list.

Suppression IDs stay in memory by broadcaster and Twitch stream ID, surviving
reconnects within the running app. Nothing is saved to disk. Restarting the app
resets this history. Each new broadcast establishes a silent baseline. Offline
chat uses a separate in-memory session, without overwriting live broadcast
history. Switching between live and offline establishes a new silent baseline.
Polling stops when disabled or signed out. Failed or incomplete snapshots do not
announce users or clear the baseline. Twitch updates the participant list with a
delay, so arrival cards do not represent exact join times. Reading chatters
requires `moderator:read:chatters`. Existing users may need to select
**Reconnect Twitch** under **Notifications** to grant it.

## Composer and sender emotes

The composer places **Sign out of Twitch** to the left of the input, **Send** to
the right, and the emote button inside. `Enter` sends a message and
`Shift+Enter` adds a line. The picker opens above the composer inside the
overlay frame, supports search and refresh, and inserts the emote code at the
current selection with a 500-character limit.

Emotes come from Helix `GET /chat/emotes/user`, following every pagination
cursor with the authenticated sender's user ID and the current broadcaster ID.
The picker includes only the Twitch emotes available to the sender.

The emote list and owner names are cached in memory for the current sender and
channel. Reopening the picker reuses the list. **Refresh emotes** reloads it
explicitly. Concurrent opens share one load, and failed loads can be retried.
The list is grouped by owner, with one alphabetical grid per owner and no
category subtitles. Owner names are resolved through batched Helix Get Users
requests. Group counts, hover tooltips and automatic app-wide scrollbars are
hidden. The emote picker has its own thin, rounded 6px scrollbar with a 48px
minimum thumb length that stays visible while the list is scrollable. Static
previews are preferred where available. Animated-only emotes are also supported.

OAuth sign-in requests `user:read:emotes`. Loading errors have a retry action
and do not prevent typing or sending ordinary messages.

## Optional 7TV and BetterTTV emotes

Both providers are off by default, including existing installations without
saved integration preferences. Open chat settings and use the **Integrations**
section to enable 7TV and BetterTTV independently. Changes save automatically
and apply to visible messages and the open emote picker without reconnecting.
Disabling a provider immediately restores its emote codes to text. Delayed API
responses cannot restore disabled entries. Re-enabling may reuse cached sets.

Preferences are stored alongside the overlay settings in SharedPreferences.
`main.dart` supplies the saved `ThirdPartyEmoteOptions` and a separate
`ThirdPartyEmotes` HTTP client to the chat session. There are no integration
build flags. Disabled providers issue no new catalog requests and contribute no
images or picker entries. Twitch authentication headers are never used for
third-party requests.

Enabled global and channel sets load in parallel on joining or enabling an
integration, without blocking EventSub. BTTV includes both owned and shared
channel emotes. 7TV uses each set's alias and selects a supported image variant
from the supplied CDN files. Channel names override globals, with 7TV taking
precedence over BTTV within the same scope. Native Twitch fragments always
retain their identity, including Giant Emotes.

The picker groups entries under Twitch owners, 7TV and BetterTTV. Selecting an
entry inserts its code into the normal Twitch message composer.

Matching is case-sensitive and only replaces whole whitespace-delimited tokens
in plain text fragments. Original messages remain unchanged for replies and
moderation. Loading or refreshing the catalog updates already visible messages,
including history. Third-party images preserve their proportions at 28 pixels
high, bounded by the message width and a 140-pixel maximum. Animations follow
the existing GIF playback setting. Image failures fall back to the original
code.

Catalog metadata is cached for 30 minutes and checked once per minute while
connected. Failed requests preserve the last good set and back off for 30
seconds. A missing channel account is an empty set. The picker's refresh button
forces catalog reloading. Responses from a departed session cannot replace the
active catalog. Image files use the existing disk cache.

The overlay uses the joined channel's sets, including for Shared Chat messages.
Source-channel sets, personal emotes, zero-width/modifier composition, cosmetics
and provider event streams are not implemented. Modifier emotes remain text and
are omitted from the picker until composition is supported.

## Reply and delete actions

In setup mode, hover a message (or focus its actions with the keyboard) to
reveal **Reply** and **Delete**. The buttons float over the message, preserving
its width and line wrapping when setup mode changes. Reply shows a cancellable
author/quote preview above the input and sends Twitch's
`reply_parent_message_id`. `Escape` closes the emote picker first, then cancels
a reply. Drafts survive failed sends and cancelled replies. A newer draft/reply
is retained when an earlier send completes.

**Delete** is available for eligible viewer messages in the signed-in
broadcaster's own channel. It calls Helix with an explicit message ID and never
clears the whole room. Twitch prevents deletion of the broadcaster's or other
moderators' messages, or messages older than six hours. Only successful deletion
removes a message locally. EventSub also synchronizes moderation from Twitch.
Missing/replaced reply targets are cleared from the composer without clearing
its draft.

The timeline also reflects moderation events that delete a message, clear one
user's messages, or clear the entire chat.

OAuth sign-in also requests `moderator:manage:chat_messages` for message
deletion.

## Session recovery

The overlay validates the access token at startup and hourly while signed in.
Validation refreshes rejected access tokens before requesting login. Helix
retries a request once after a 401, sharing one refresh across concurrent
requests and persisting the replacement pair before validating it. Public Twitch
refresh tokens are single-use. Network failures, rate limits and server outages
retain the account and retry through the existing reconnect loop. Signing out
invalidates pending refresh work.

WebSocket handshakes, welcome messages and subscription setup have separate
deadlines. A stalled connection is closed and retried, including a failed server
migration, while existing messages remain visible. Incoming messages during a
migration do not clear the reconnect indicator. EventSub keepalive timeouts
close the underlying socket. Only Pong replies are sent to the EventSub server.
New connections request Twitch's minimum 10-second keepalive interval, with a
2-second watchdog margin. Retry pauses grow from 1 second to a maximum of 5
seconds plus up to 0.5 seconds of jitter. Recovery still requires a successful
WebSocket handshake and chat subscription requests.

Revoked authorization requires signing in again. Removed users or unsupported
chat subscription versions show a connection failure instead of a connected
indicator. An unavailable optional rewards subscription leaves ordinary chat
working. Helix requests have network and overall deadlines and cancel on
timeout.

Device Code sessions store the access and refresh tokens, client and user IDs,
login, scopes, and expiration time as JSON under `twitch_oauth_device` in
`SharedPreferences`. The previous `twitch_oauth` entry is left in place. The
first Device Code sign-in starts a fresh session.

## Differences from Twitch web chat

- Cheermotes currently render as colored text, without Twitch Bits animations.
- Sub-only messages, user introductions and Power-ups retain a generic
  highlight. Message effects are not implemented.
- Announcements and other notices share a common card. Watch streaks,
  modiversaries, charity donations, and Shared Chat notices display the
  system text supplied by Twitch.
- Pinned messages, polls, predictions, Hype Train, goals and shoutout cards
  are not implemented. These require separate events/API handling.
- AutoMod held-message queues, suspicious-user/moderator notices, chat mode
  updates and whispers are not subscribed to or rendered.
- Reply context and a reply composer are supported. Thread navigation is not implemented.
- Previous chat history depends on Recent Messages availability. The current
  third-party emote catalog applies to historical messages.
