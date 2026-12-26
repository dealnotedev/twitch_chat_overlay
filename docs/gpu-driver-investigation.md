# Windows GPU driver update: capture procedure

The failure under investigation is a Flutter window that stops updating during
a graphics driver update and only recovers after restarting the application.
The capture has to happen before restarting the frozen process.

## Captured incident: 2026-11-05

Reproduced on this machine with Flutter 3.47.1 / Dart 3.13.1, framework
`6655482ec06e547f90abf8ae7590466f4415978d`, engine
`5d531788691ec3404cac0cee66ead4007b177363`, Windows build 26300.

- NVIDIA GeForce RTX 4080 driver changed from `32.0.16.1088` to
  `32.0.16.2114`. Intel UHD 770 stayed at `32.0.101.7088`.
- Both the real Skia overlay (PID 23644, Release) and the plugin-free Skia
  probe (PID 33608, Profile) froze visually during the update, confirmed by
  the user. The same renderer is explicitly selected in both native runners.
- Both engine logs continuously report `EGL Error: Context Lost (12302)` and
  `Could not make the context current to acquire the frame.`
- The old probe's Dart timer, UI build counter, and engine frame timing count
  continue advancing. Both native windows still respond to WM_NULL. This is
  a rendering failure, not a stopped process; frame timing callbacks alone
  produce a false indication of successful display updates in this incident.
- A fresh process of the identical Skia probe executable (PID 21152) works
  after the update, while the old process remains frozen. The user confirmed
  that the new arrow rotates and the old one remains still. The new process's
  stderr is empty, while the old process keeps reporting context loss.
- Saved three full dumps per frozen process and one healthy baseline dump
  per process. CDB opened the dumps and loaded matching private Flutter PDB
  symbols from the installed SDK. The sampled main threads are in the native
  message loop; this alone does not establish the state of every thread.

Artifacts are under `.dart_tool/gpu-diagnostics/sessions/20261105-015807-060/`:

- `capture-20261105-015922-741/`: complete healthy baseline, two dumps.
- `capture-20261105-020431-793/`: frozen state, six dumps, module metadata,
  application symbols, and Windows events.
- `skia-heartbeat.jsonl`, `skia-stderr.log`, `process-samples.jsonl`:
  old-probe execution, engine errors, and native responsiveness.
- `app-stdout.log`, `app-stderr.log`: copied from the earlier launch session
  `20261105-015452-851/`, where the actual overlay was started.
- `preserved-engine-profile/` and `preserved-engine-release/`: exact engine
  DLLs, matching PDBs, and SHA-256 hashes for offline analysis.
- `probe-frozen-symbolized.txt`, `overlay-frozen-symbolized.txt`: thread
  stacks with private engine symbols. The earlier `*-threads.txt` files have
  only export-level engine symbols and are less informative.
- `fresh-skia-control/`: post-update control process and its independent logs.

The verified failure boundary is loss of the existing EGL rendering context
across a driver update, which this Flutter build does not recover from in the
observed processes. The minimal probe rules out Twitch, the overlay's custom
window policy, tray integration, and application plugins as necessary causes.
It does not distinguish the underlying ANGLE/D3D device-loss mechanism or
establish that one particular GPU vendor is uniquely affected.

The installed engine source's `egl::Context::MakeCurrent` logs and returns
false on `eglMakeCurrent` failure. `GPUSurfaceGLSkia::AcquireFrame` then returns
no frame. These paths explain the captured errors; they do not by themselves
prove that no other engine recovery path exists.

The next implementation experiment should test native device/context recovery,
or controlled engine recreation with application state restored. Detecting only
WM_DISPLAYCHANGE, increasing redraw frequency, or counting frame timings is not
a validated fix. No production recovery change has been applied or verified.
The driver update remains a human-triggered reproducer; no automated GPU reset
has been attempted. A future recovery fix still needs an equivalent device-loss
test that verifies actual visible output and state preservation.

## Preparation

Run in PowerShell from the project root, using the same Windows account as the
application. Diagnostics and full process dumps stay under the ignored directory
`.dart_tool/gpu-diagnostics/`. Dumps contain application memory and may contain
Twitch tokens; keep them local until reviewed.

```powershell
.\tool\gpu_driver_diagnostics.ps1 -Mode Prepare
flutter build windows --release --no-pub
.\tool\gpu_driver_diagnostics.ps1 -Mode Start -AppPath .\build\windows\x64\runner\Release\twitch_chat_overlay.exe
.\tool\gpu_driver_diagnostics.ps1 -Mode Status
.\tool\gpu_driver_diagnostics.ps1 -Mode Capture -DumpCount 1 -Note healthy-baseline
```

`Prepare` generates an isolated Windows Flutter project in `build/gpu-driver-probe`,
copies `tool/gpu_driver_probe.dart` into it, and builds it in Profile mode. The
runner explicitly selects Skia. The real overlay remains on its existing Skia
renderer. No production source is changed.
The script downloads ProcDump from Microsoft and verifies its signature.
`Capture` runs ProcDump with `-accepteula`, which accepts the Sysinternals
license terms. Review those terms before running the capture.

The Skia probe window must be visible with a rotating arrow. Verify that its
Click check button increments. `Status` should show rising `ticks`, `uiFrames`,
and `rasterFrames` between two invocations. Baseline capture briefly pauses each
process; a short pause caused by the capture itself is expected.

## During the driver update

Keep the overlay and the Skia probe open and visible. Leave Flutter, app versions,
renderer settings, display settings, and plugins unchanged during the experiment.
The driver update is started manually by the user; this script never changes
drivers, disables a GPU, or triggers a graphics reset.

```powershell
.\tool\gpu_driver_diagnostics.ps1 -Mode Mark -Note driver-update-start
```

Once the installer completes, record whether the probe arrow still moves
and whether the overlay updates. If a window freezes, first capture its
untouched state, before resizing, minimizing, closing it, or attempting recovery:

```powershell
.\tool\gpu_driver_diagnostics.ps1 -Mode Mark -Note driver-update-finished-window-frozen
.\tool\gpu_driver_diagnostics.ps1 -Mode Status
.\tool\gpu_driver_diagnostics.ps1 -Mode Capture -Note after-driver-update
```

Capture takes three full dumps per process, with at least five seconds between
samples. It captures all session processes and any running `twitch_chat_overlay`
process. Use `-TargetProcessId 1234` to include an additional known process.
Do not use `procdump -h` as the sole trigger: a frozen Flutter image can have a
responsive native message loop and never meet Windows' hung-window definition.

After the first capture, try the probe's Click check button. Note whether its
log records `click` even if its displayed counter stays frozen. A second capture
after trying a resize can document whether a redraw restores the surface. Only
then restart the app and record whether a new process draws correctly.

## What the evidence distinguishes

| Evidence | Meaning and limits |
| --- | --- |
| `*-heartbeat.jsonl`: `ticks` continues | The probe's Dart event loop is still executing its timer. This does not prove rendering or networking is healthy. |
| `uiFrames` continues, `rasterFrames` stops | Widget builds continue while engine frame timing reports stop. Inspect native stacks and renderer errors. |
| Both counts continue but the visible image freezes | Timing reports do not prove successful presentation. Investigate the surface, composition, and graphics backend. |
| `process-samples.jsonl`: `wmNullResponded` is false | The native top-level window did not answer a bounded WM_NULL probe. Confirm its thread state in the dumps. |
| `minimized` is true or lifecycle is hidden | Lack of frames can be ordinary throttling; do not classify this alone as a failure. |
| Only the actual overlay freezes | The minimal probe did not reproduce that app-specific failure. Keep investigating the actual process and its plugins. |
| The minimal Skia probe freezes too | Captures reproduce the failure without Twitch, tray, overlay policy, or application plugins. |

The file includes UTC timestamps and monotonic uptime. `markers.jsonl` anchors
the installer actions. `before-environment.json` and capture environment files
record both GPU driver versions, the Windows version, and process state.
Each capture saves loaded module paths/versions, available application
PDBs, dump output, and relevant Windows System/Application events. Standard output
and error are redirected for processes started by the script. Each process dump
can be opened in the installed Windows SDK CDB/WinDbg; compare all native thread
stacks across samples, using symbols that match the captured DLL exactly.

The native monitor exits after two hours, when targets exit, or on:

```powershell
.\tool\gpu_driver_diagnostics.ps1 -Mode Stop
```

Stopping the monitor leaves all application windows running. Close the probe
windows after the experiment. Do not run `flutter clean` before preserving the
session and exact binaries/symbols from the build directories.

## Upstream references

- [Flutter #88007: freeze while updating the GPU driver](https://github.com/flutter/flutter/issues/88007)
- [Flutter #124194: rendering stops after disabling the GPU](https://github.com/flutter/flutter/issues/124194)
- [Microsoft ProcDump flags and dump contents](https://learn.microsoft.com/en-us/sysinternals/downloads/procdump)
- [Microsoft: Direct3D device removal scenarios](https://learn.microsoft.com/en-us/windows/uwp/gaming/handling-device-lost-scenarios)

These reports guide evidence collection; they do not establish the cause of
this machine's failure. Actual driver-update reproduction and recovery
verification remain required before calling a fix successful.
