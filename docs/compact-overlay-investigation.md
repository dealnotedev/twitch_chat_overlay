# Sizing the window to fit the chat in click-through mode

The investigation started with Twitch Chat Overlay 1.7.1, revision `ad81e80`. The implementation results and the preliminary experiment are reported separately below.

## Implementation checks

In click-through mode, the single Win32 window and its Flutter child window now fit the saved chat frame. In interactive mode, the window expands to cover all monitors again. The app starts with the window hidden and requests that Windows show it only after applying the geometry and capture settings.

Before the tray implementation changed, the compact window passed the Windows Release build, static analysis, and all 359 app tests. Two isolated Win32 test runs added 120 checks of the platform channel state and 112 checks using the actual `OverlaySurface`. Each run included 100 mode switches. The tests used local chat data, a simulated tray, and an in-memory store.

| Stage | Physical bounds of the main and child windows | Local GPU memory |
| --- | --- | ---: |
| First request to show the window | 960 × 1080 at (960, 270) | 26.8 MiB |
| Interactive mode | 7680 × 2160 at (0, 0) | 255.9 MiB |
| After moving, changing the width, and locking the chat | 1029 × 1080 at (1056, 327) | 66.9 MiB |
| After moving to the second monitor and switching modes repeatedly | 1029 × 1080 at (4896, 327) | 66.9 MiB |

In a separate test with a static chat and no additional frames, the old buffers were still allocated after 15 seconds. To release them, the [Flutter code](../lib/platform/overlay_host.dart#L156) allows the engine to render up to 12 additional frames after the window shrinks. In the final run on the RTX 4080, memory usage fell to 66.9 MiB within 103 ms of locking the chat. Monitoring for 5.6 seconds confirmed that the app did not redraw continuously. The time to release memory was specific to that run.

The checks covered both windows’ bounds and the stability of their handles, the click-through and no-activation flags, the capture exclusion setting at the first request to show the window, the full-desktop fallback, draft preservation, and ending a drag with the hotkey. The test window stayed hidden. Only that window received the test `WM_HOTKEY`, `WM_DISPLAYCHANGE`, and `WM_DPICHANGED` events. The tests simulated mixed DPI settings and disconnecting and reconnecting a monitor. A live session is still needed to check for visible flicker, verify game focus and actual click-through behavior, register the global hotkey, and inspect OBS output.

## Preliminary investigation

**We recommend using a single Win32 window.** In click-through mode, the window and its Flutter child surface should fit the saved chat frame exactly. In interactive mode, the same window should expand to cover the entire virtual desktop. The settings panel, banner, movement between monitors, and eight resize handles should continue to work as before.

On a 7680 × 2160 desktop, the test saved **168.5–191.5 MiB of local GPU memory** depending on chat size. Savings were smaller on a single Full HD display. If click-through behavior is the only goal, the original implementation is sufficient.

## Measurements

The tests ran in a hidden window on the local Windows machine (build 26300) with a GeForce RTX 4080, Flutter 3.47.1, Release AOT, and Skia. The virtual desktop measured 7680 × 2160 physical pixels, and the window used 144 DPI (150%). The 4K and Full HD comparisons used different test window sizes with the same monitor configuration.

| Full window (px) | Chat frame (px) | Local GPU memory before → after (MiB) | Savings (MiB) |
| --- | --- | ---: | ---: |
| 7680 × 2160 | 2150 × 1555 | 223.23 → 54.73 | **168.50** |
| 7680 × 2160 | 1075 × 1555 | 223.23 → 31.73 | **191.50** |
| 3840 × 2160 | 1075 × 1555 | 115.79 → 31.73 | **84.06** |
| 1920 × 1080 | 538 × 778 | 37.04 → 14.73 | **22.31** |

The panel sizes serve as comparison points. The [default layout](../lib/overlay/overlay_layout.dart#L47) uses 28% of the available width and 72% of the available height. The first row applies those proportions to the entire desktop and the second to one 4K display. The tests did not read the user’s saved settings.

**Control test with a window region.** Toggling `SetWindowRgn` five times at a fixed 7680 × 2160 yielded 223.23 MiB in every sample. [A window region limits the visible area](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwindowrgn). The Flutter child window remained 7680 × 2160, so this approach failed to meet the window size requirement.

**Switching cost.** The first row involved 41 resizes in one run. The median duration of a `SetWindowPos` call was 9.2 ms, the 95th percentile was 14.8 ms, and the maximum was 16.1 ms. These times include synchronous resizing of the child window. The test did not measure the time from pressing the hotkey to seeing the correct frame on screen. A separate run that started with the compact window and switched modes ten times produced the same GPU memory readings for both sizes.

**System memory.** The process working set stayed around 71–75 MiB in the main run. Private committed memory (`PrivateUsage`) briefly reached 490 MiB. A sample taken 13 seconds after the last switch to compact mode showed 128 MiB. Samples from a separate run reached 509 MiB. The tests did not establish a reduction in physical RAM usage. Do not add [process memory counters](https://learn.microsoft.com/en-us/windows/win32/api/psapi/ns-psapi-process_memory_counters_ex) and [DXGI memory readings](https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/nf-dxgi1_4-idxgiadapter3-queryvideomemoryinfo) together.

### Method and limitations

- The test used one hidden `WS_POPUP` window with `WS_EX_LAYERED`, `WS_EX_TRANSPARENT`, `WS_EX_NOACTIVATE`, and `WS_EX_TOOLWINDOW`. As in the app, the Flutter child window resized to fit the client area on `WM_SIZE`. The test did not require focus, always-on-top mode, or a global hotkey.
- Each pair of sizes used the same `dart:ui` scene with a translucent panel, bars representing messages, and a moving dot. The test requested frames every 33 ms. It did not use Twitch, plugins, real text, or GIF decoding.
- The test sampled `CurrentUsage` on Flutter’s graphics adapter using `IDXGIAdapter3::QueryVideoMemoryInfo`, node 0, segment group `LOCAL`. It took the first sample after 1.5 seconds, waited 1.4 seconds after each of the first two transitions, then waited 280 ms after each subsequent transition. It sampled again 2.2 seconds after the series ended and, in the long run, once more 10.8 seconds later. Each of the other three rows involved nine transitions.
- The results show how surface size affects memory usage with this driver. A visible overlay needs separate checks for Windows desktop composition, flicker, game FPS, input latency, and actual resource usage. The [earlier memory investigation](memory-investigation.md) compared renderers and did not measure the effect of resizing.

## Why resizing the window helps

In the original implementation, [Win32 creates a window spanning all monitors](../windows/runner/win32_window.cpp#L126). [Flutter receives the same dimensions](../windows/runner/flutter_window.cpp#L26). [Click-through mode](../windows/runner/overlay_window_policy.cpp#L84) changes the input styles while explicitly preserving the window size and position. [The layered window styles already let mouse events pass through](https://learn.microsoft.com/en-us/windows/win32/winmsg/window-features#layered-windows).

With Skia, the [Flutter compositor for Windows](https://api.flutter.dev/windows-embedder/compositor__opengl_8cc_source.html) copies the layer across its full width and height. In the first row of the table, resizing reduces the area by about 80%. This reduces the amount of data copied per frame, especially when animations trigger frequent updates. These measurements cannot predict changes in GPU load or game FPS. For a static chat, the main expected benefit is lower memory usage.

[Flutter recreates the EGL surface on resize](https://api.flutter.dev/windows-embedder/flutter__windows__view_8cc_source.html#l00822). The installed engine uses a 100 ms timeout when synchronizing with the new frame. The measured call usually took much less time. Keeping the large window fixed while the user drags or resizes the panel in interactive mode should avoid repeated memory allocations.

## Proposed solution

1. **Keep one main window, one Flutter engine, and one chat widget tree.** This preserves the global hotkey, always-on-top behavior, and [capture exclusion](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwindowdisplayaffinity). A second window would complicate focus and state transfer, and the large surface could keep using memory.
2. **Track desktop and window dimensions separately.** Use the [saved monitor ID and fractional coordinates](../lib/overlay/overlay_layout.dart#L289) to calculate the chat frame in full desktop coordinates. Scale the edges to physical pixels, add the [virtual screen origin, which can be negative](https://learn.microsoft.com/en-us/windows/win32/gdi/the-virtual-screen), and round each edge once. Avoid writing rounded dimensions back to the settings.
3. **In click-through mode**, apply the calculated bounds with [SetWindowPos](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwindowpos) without activating the window. In Flutter, position the [chat panel](../lib/overlay/overlay_surface.dart#L115) at the local origin (0, 0) and fill the client area. Do not reapply the fractions to the smaller window. Keep its size fixed even when chat is empty. Keep the indicators, update notice, and sign-in UI inside it.
4. **In interactive mode**, restore the full virtual desktop and the existing panel positioning. Use the same calculation for target bounds when switching modes, in [WM_WINDOWPOSCHANGING](../windows/runner/overlay_window_policy.cpp#L123), and in the [display and DPI change handlers](../windows/runner/win32_window.cpp#L187). The last two paths originally forced the window back to full size. The child window already updates on `WM_SIZE`.
5. **Coordinate transitions.** In the original implementation, the [hotkey changes the mode in Win32](../windows/runner/overlay_window_policy.cpp#L143) before notifying Dart. [Calls from Dart](../lib/platform/overlay_host.dart#L109) update the mode after Win32 responds. Use the latest bounds in memory, including any movement just before the hotkey press. Send the mode and target geometry together and ignore stale acknowledgments. On failure, fall back to the full-desktop click-through window.
6. **Start with a hidden window.** The engine receives the dimensions before the app [loads the saved layout](../lib/main.dart#L32). Test starting with a small hidden window to avoid a peak allocation. Show it after the capture settings take effect and a frame with the correct geometry is ready. Do not block Flutter UI startup by waiting synchronously for a frame.

## Key risks and pre-release checks

| Risk | Check or mitigation |
| --- | --- |
| Chat moves or changes scale between modes | Test monitors at 100%, 125%, 150%, and 200% scaling, displays to the left and above the primary display, and a chat frame crossing a display boundary. On a [DPI change](https://learn.microsoft.com/en-us/windows/win32/hidpi/wm-dpichanged), keep the physical bounds fixed and check content scaling separately. At 150%, the minimum size of 320 × 220 logical pixels occupies 480 × 330 physical pixels. Applying that minimum again can enlarge the window. |
| Brief flash, stretching, or focus loss | Record the screen during rapid mode switches, including while dragging. Check the lock button, Ctrl+Shift+O, the tray, sign-in, and updater launch. In click-through mode, the game should receive clicks both inside and outside the chat frame. |
| Loss of saved placement when a monitor disconnects | Temporarily show the chat on the primary monitor. When the other monitor reconnects, restore the previous placement unless the user has moved the chat. Test across restarts and check for drift after 100 mode switches. |
| Clipped shadow or lost state | If the window fits the chat exactly, disable the [outer shadow](../lib/overlay/overlay_surface.dart#L315) only in click-through mode. Check the draft, scroll position, GIFs, connection status, and chat history. |
| Capture issues | Test screen recording with capture exclusion on and off. Check the first visible frame, both modes, and restoring the window from the tray. If using a window capture source, test it separately because the window changes size. |
| Temporary increase in committed memory | Compare visible Release builds under the same workloads, including idle periods and GIF playback. Measure GPU memory, working set, private bytes, and time to a stable frame after repeated mode switches. Test integrated graphics as well. |

All **45 existing tests** passed across nine files covering layout, displays, gestures, Windows integration, the view model, the tray, sign-in, settings, and the adaptive list. These tests covered the original behavior. The [monitor change test](../test/overlay_gesture_test.dart#L46) expected the panel to move within the large window. Compact mode needs a screen-coordinate check that accounts for window position and DPI, plus a separate test with a real Win32 window.

**Release decision.** The savings on large desktops justify implementing the change. Before release, check visible transitions and verify that the chat retains its geometry across displays with different DPI settings. For Full HD alone, the measured savings of about 22 MiB make this a lower priority.
