# Windows overlay

The global `Ctrl+Shift+O` shortcut shows the overlay and switches between
click-through and setup modes. It leaves the settings panel closed.

## Window behavior

In click-through mode, a single transparent Win32 window and its Flutter
rendering surface fit the saved chat frame, even across multiple monitors.
The window passes clicks through without taking focus. Unlocking it expands
the window across the virtual desktop so the user can move chat by its header
and resize it with any of the eight handles.

The runner uses `HWND_TOPMOST`, enforces the topmost position once per second,
and protects it through `WM_WINDOWPOSCHANGING`. See the
[window sizing investigation](compact-overlay-investigation.md) for measurements
and mode-switch checks.

The app saves the layout relative to the chosen monitor across restarts and
resolution changes. Connecting a display to the left of or above the primary
keeps the chat in place. If the chosen monitor disconnects, chat moves to the
primary and returns on reconnection unless the user has moved it. Older layouts
adopt their current monitor on first launch after upgrading.

### Connection and empty chat

Once signed in, click-through mode hides the header so chat fills the frame.
A green dot in the top right indicates a live connection. A compact status
label appears if the connection fails. See [viewer count](twitch-chat.md#viewer-count)
for the adjacent indicator.

During the first 20 seconds after launch, a connected but empty chat shows a
hint in click-through mode. It fades over 0.5 seconds or disappears immediately
on the first message. Message expiration, clearing chat, reconnecting, and
switching modes never restart the countdown. Setup mode always shows the hint
when connected chat is empty. Locking chat hides the hint again if the countdown
has elapsed or a message dismissed it. The shortcut works even after the hint
disappears.

### Tray menu

Click the notification area icon to show the overlay without switching modes.
Right-click to show or hide it, open **Configure overlay**, check for updates,
or save the layout and exit. Hiding leaves chat connected. **Configure overlay**
and the global shortcut both reveal a hidden overlay. The runner restores the
icon after Explorer restarts and removes it on exit.

## Chat settings

The gear in the unlocked header and **Configure overlay** in the tray open the
same panel beside chat. The panel scrolls on small screens and preserves the
saved chat dimensions. Close it with the gear, the close button, or `Escape`.
Locking the overlay closes it too. Changes to appearance, message behavior, and
read-mode indicators take effect immediately and save automatically.

- **Background transparency** adjusts backgrounds from 0% to 100% while keeping
  text and Twitch images visible. **Content transparency** fades chat and window
  decoration while keeping setup controls visible. Releasing a slider saves its value.
- **Chat font size** ranges from 12 to 24 in steps of 0.25. **Chat font weight**
  ranges from 300 to 900 in steps of 100. Both show live values. Message text
  scales proportionally while controls, the composer, and status indicators
  keep their sizes. The app bundles upright Inter 4.1 fonts in all supported
  weights for offline use without installing fonts in Windows.
- **Message lifetime** defaults to unlimited (∞). Use the minus and plus controls
  to select 1–60 minutes for a smooth fade-out. One step below 1 minute restores
  unlimited lifetime. See [chat history](twitch-chat.md#chat-history) for expiration
  after a restart.
- **Notifications** controls [New users in chat](twitch-chat.md#new-users-in-chat),
  **Raids**, **Subscriptions**, **Channel Points rewards**, **Power-ups**, and
  [New followers](twitch-chat.md#new-followers). Each switch immediately
  [filters the current chat](twitch-chat.md#notification-settings) and saves
  your choice. If **New followers** is locked, select **Reconnect Twitch**
  to grant access. You can keep using chat without granting it.
- **Indicators** lets you show or hide **Viewer count** and **Connection indicator**
  independently in locked mode. Click or drag the switch, or focus it with
  `Tab` and press `Space`. Clicking the label leaves the setting unchanged.

In setup mode, the UK/EN button switches between English and Ukrainian.
The app saves the selection in `SharedPreferences` and restores it on startup,
including the tray menu. Flutter generates the localized strings with `gen_l10n`.

### Screen capture

**Screen capture → Hide overlay from capture** is off by default. The runner
applies the saved setting before the first visible frame. Enabling the setting
uses `WDA_EXCLUDEFROMCAPTURE`. Disabling it uses `WDA_NONE`. If Windows rejects
a change, the previous setting stays active and the panel shows an inline error.

Exclusion works with supported Windows capture APIs on Windows 10 version 2004
or newer. Earlier versions treat the flag as `WDA_MONITOR`. See
[Microsoft's display affinity documentation](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwindowdisplayaffinity).

## Rendering and memory

The Windows runner explicitly uses Skia. On the tested integrated AMD GPU,
Impeller used substantially more shared GPU memory (system RAM). Switching a
Release build to Skia reduced the process working set from about 829 MiB to
210 MiB. Debug builds also retain the development runtime and tooling.

See the [memory investigation](memory-investigation.md) for the measurements
and their limitations, the [renderer comparison](renderer-comparison.md) for
the compact window, and the [GPU driver investigation](gpu-driver-investigation.md)
for the diagnostic procedure.
