# Skia and Impeller for the compact Windows overlay

**Keep Skia** in the [Windows runner](../windows/runner/main.cpp#L37-L40).
In the most common scenario, where only the chat appears over the game,
Skia used 81% less graphics memory on the RTX 4080 and 77% less on the
Intel UHD 770. Skia also handled incoming messages and opened the editor
faster on both GPUs.

On Intel, Impeller had a lower median raster time in the editor when
continuously redrawing two 4K displays. However, its p95 raster time was
more than twice Skia’s, and the editor used almost 1 GiB of graphics memory.
These results give us little reason to switch renderers based on the GPU.

## Chat at four messages per second

After warm-up, each run sent 24 messages at 250 ms intervals. Flutter
scheduled its own frames. We measured the time from sending a message
to the local stream until Flutter finished rasterizing the next frame.
Each pair shows the median and p95, in that order. Lower values are better
for both. The p95 value is the threshold at or below which 95% of the
measurements fall.

| GPU and mode | Skia (ms) | Impeller (ms) | Skia CPU time (ms) | Impeller CPU time (ms) |
| --- | ---: | ---: | ---: | ---: |
| RTX 4080 · chat | 11.3 / 14.4 | 39.8 / 65.4 | 2172 | 4813 |
| RTX 4080 · editor | 12.4 / 16.0 | 52.1 / 69.5 | 2406 | 4570 |
| UHD 770 · chat | 11.0 / 14.3 | 51.8 / 170.5 | 2188 | 7289 |
| UHD 770 · editor | 76.3 / 111.2 | 102.5 / 139.2 | 2664 | 3609 |

CPU time is the sum across all threads in the process over a single
interval of about 6.4 s. In compact mode, Impeller used about 2.2 times
as much CPU time as Skia on the RTX and 3.3 times as much on Intel.
In each of the two compact chat runs on Intel, Impeller rendered two
incoming messages in a single frame. We measured latency separately for
each message.

On the RTX 4080, rasterizing the next frame in compact chat took more
than 16.67 ms for all 48 messages with Impeller and 0 of 48 with Skia.
Measuring each arrival separately reveals delays that faster animation
frames can mask.

### Memory (MiB)

Each value is the average of two snapshots taken at the end of the
corresponding phase. The first three numeric columns show the process’s
local graphics memory usage as reported by DXGI. The last two show its
resident memory (working set).

| GPU | Renderer | Chat | Editor | Back in chat | Chat RAM | Editor RAM |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| RTX 4080 | Skia | 38.0 | 249.5 | 48.8 | 109.8 | 122.0 |
| RTX 4080 | Impeller | 199.6 | 861.9 | 75.3 | 202.3 | 244.6 |
| UHD 770 | Skia | 50.4 | 270.0 | 60.7 | 167.7 | 399.0 |
| UHD 770 | Impeller | 218.6 | 968.7 | 228.1 | 408.2 | 1394.5 |

Graphics memory and working set figures can overlap, so do not add them
together. Intel integrated graphics uses system memory. See
[Microsoft’s documentation on CurrentUsage](https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/ns-dxgi1_4-dxgi_query_video_memory_info)
and [Intel’s guide to integrated graphics memory](https://www.intel.com/content/www/us/en/support/articles/000020962/graphics.html).

After shrinking the window, [OverlayHost](../lib/platform/overlay_host.dart#L152-L168)
requests up to 12 additional frames to release large buffers. We took the
final snapshot about 1.95 s after returning to chat. In one of the two
Impeller runs on Intel, graphics memory usage was still 505.3 MiB after
550 ms. Over the next 1.4 s, the renderer drew 10 more frames and memory
usage fell to 233.8 MiB. The other seven runs at a fixed message rate
produced no frames during that interval. This test was too short to assess
memory leaks over several hours of use.

## Switching modes

We measured the time from the command until the renderer finished
rasterizing the first frame with the correct window size and chat position.
Values are in milliseconds, shown as median / p95. Each row covers two runs
of 25 cycles each. We checked the geometry on the first cycle of each run
but excluded that cycle from the timings, leaving 48 measurements in each
direction.

| GPU | Renderer | Open editor | Return to chat |
| --- | --- | ---: | ---: |
| RTX 4080 | Skia | 20.7 / 27.1 | 10.6 / 18.3 |
| RTX 4080 | Impeller | 39.4 / 65.8 | 11.2 / 24.2 |
| UHD 770 | Skia | 24.4 / 32.7 | 38.7 / 94.8 |
| UHD 770 | Impeller | 85.1 / 206.2 | 51.8 / 107.7 |

All 400 transitions passed the checks. The original Win32 and Flutter
windows, the `ChatPanel` instance, the chat position and the capture
exclusion flag all stayed intact. The click-through and activation styles
matched each mode. In all eight runs, the renderer produced no new frames
during the 2.45 s idle period after the last switch. This test used an
empty chat with capture exclusion enabled. We did not verify OBS output
separately.

## Continuous rendering

To compare the renderers over the same number of frames, we requested
240 frames per run and sent one message every 10 frames. Each row covers
480 samples per mode. In this test, the message rate depends on rendering
speed. The first two numeric columns show the median and p95 raster time
per frame. The last two show the mean time to render 240 frames.

| GPU | Renderer | Chat (ms) | Editor (ms) | 240 chat frames (s) | 240 editor frames (s) |
| --- | --- | ---: | ---: | ---: | ---: |
| RTX 4080 | Skia | 1.5 / 2.3 | 1.4 / 2.1 | 1.67 | 1.67 |
| RTX 4080 | Impeller | 5.4 / 23.4 | 4.6 / 35.1 | 2.22 | 2.37 |
| UHD 770 | Skia | 1.6 / 2.1 | 39.6 / 45.1 | 1.67 | 9.23 |
| UHD 770 | Impeller | 8.9 / 43.5 | 29.3 / 102.2 | 3.42 | 7.79 |

On Intel, both renderers frequently exceeded the 16.67 ms frame budget
for 60 Hz when drawing the entire desktop. To improve editor performance
on integrated graphics, first investigate the cost of drawing the
7680 × 2160 area. Skia showed no such slowdown in compact mode.

## Test conditions and limitations

- Windows x64, Flutter 3.47.1, Dart 3.13.1, Release AOT. Two displays
  formed a 7680 × 2160 desktop. The primary display ran at 144 Hz and
  the window used 150% scaling. Chat occupied 960 × 1080 physical pixels
  on the primary display.
- A single hidden test runner used the project’s window code and the
  production [OverlaySurface](../lib/overlay/overlay_surface.dart) and
  `ChatPanel` widgets. Both renderers used the same build for each GPU
  and scenario. We verified the adapter through `FlutterEngine` and the
  renderer through [ImageFilter.isShaderFilterSupported](https://api.flutter.dev/flutter/dart-ui/ImageFilter/isShaderFilterSupported.html)
  and the engine log.
- The chat workloads started with 60 messages and included text in three
  languages, replies, highlights, cached static PNG emotes and message
  entrance animations. Capture exclusion was off. Test doubles handled
  network requests, Twitch authentication, settings writes, the system
  tray and the global hotkey.
- We ran each of the three scenarios twice for every renderer and adapter
  combination, for a total of 24 runs. The second pass ran in reverse order.
  We pooled the raw samples from both runs and calculated percentiles using
  the nearest-rank method. With 48 measurements, the third-longest event
  determines p95, so the value can vary considerably between runs.
- [Flutter FrameTiming](https://api.flutter.dev/flutter/dart-ui/FrameTiming/rasterDuration.html)
  measures work on the raster thread. The tests did not cover the time
  it took for pixels to appear on screen, GPU utilization as a percentage,
  the impact on game FPS, animated GIF performance or visible window flicker.
  The comparison did not model differences in DPI or refresh rate between
  displays.
- The [earlier AMD investigation](memory-investigation.md) used a different
  overlay version. We excluded its results from these calculations. Repeat
  the comparison after changing the Flutter engine or substantially changing
  how the window is composed.
