[CmdletBinding()]
param(
    [ValidateSet('Prepare', 'Start', 'Status', 'Mark', 'Capture', 'Watch', 'Stop')]
    [string]$Mode = 'Status',
    [string]$SessionPath,
    [int[]]$TargetProcessId = @(),
    [string]$Note = 'driver-update-start',
    [string]$AppPath,
    [ValidateRange(1, 3)][int]$DumpCount = 3
)

$ErrorActionPreference = 'Stop'
$projectRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$diagnosticRoot = Join-Path $projectRoot '.dart_tool\gpu-diagnostics'
$probeRoot = Join-Path $projectRoot 'build\gpu-driver-probe'
$probeExe = Join-Path $probeRoot 'build\windows\x64\runner\Profile\flutter_gpu_probe.exe'
$procDump = Join-Path $diagnosticRoot 'tools\procdump64.exe'
$utf8 = [Text.UTF8Encoding]::new($false)

function Write-JsonFile($Path, $Value) {
    [IO.File]::WriteAllText($Path, (ConvertTo-Json -InputObject $Value -Depth 8), $utf8)
}

function Add-Marker($Text) {
    [IO.File]::AppendAllText((Join-Path $SessionPath 'markers.jsonl'),
        ((@{ utc = [DateTime]::UtcNow.ToString('o'); note = $Text } | ConvertTo-Json -Compress) + "`n"), $utf8)
}

function Get-Targets {
    $ids = @($TargetProcessId)
    if (Test-Path -LiteralPath (Join-Path $SessionPath 'processes.json')) {
        foreach ($entry in (Get-Content -LiteralPath (Join-Path $SessionPath 'processes.json') -Raw | ConvertFrom-Json)) {
            $candidate = Get-Process -Id $entry.processId -ErrorAction SilentlyContinue
            if ($candidate -and $candidate.Path -eq $entry.path) {
                $expectedStart = if ($entry.startedUtc -is [DateTime]) {
                    $entry.startedUtc.ToUniversalTime()
                } else {
                    [DateTime]::Parse($entry.startedUtc, [Globalization.CultureInfo]::InvariantCulture,
                        [Globalization.DateTimeStyles]::RoundtripKind).ToUniversalTime()
                }
                if ([math]::Abs(($candidate.StartTime.ToUniversalTime() - $expectedStart).TotalSeconds) -lt 1) {
                    $ids += $candidate.Id
                }
            }
        }
    }
    # Include the real application if it was opened after the probe session.
    $ids += @(Get-Process -Name twitch_chat_overlay -ErrorAction SilentlyContinue | ForEach-Object Id)
    @($ids | Sort-Object -Unique | ForEach-Object { Get-Process -Id $_ -ErrorAction SilentlyContinue })
}

function Save-Environment($Label) {
    $data = @{ utc = [DateTime]::UtcNow.ToString('o'); windows = [Environment]::OSVersion.VersionString }
    try {
        $data.gpus = @(Get-CimInstance Win32_VideoController | Select-Object Name, DriverVersion, DriverDate, PNPDeviceID)
    } catch { $data.gpuError = $_.ToString() }
    $data.processes = @(Get-Targets | Select-Object Id, ProcessName, Path, StartTime, Responding, CPU, WorkingSet64, PrivateMemorySize64)
    Write-JsonFile (Join-Path $SessionPath "$Label-environment.json") $data
}

if ($Mode -eq 'Prepare') {
    New-Item -ItemType Directory -Path (Split-Path $procDump) -Force | Out-Null
    if (-not (Test-Path -LiteralPath $procDump)) {
        $archive = Join-Path (Split-Path $procDump) 'Procdump.zip'
        Invoke-WebRequest -Uri 'https://download.sysinternals.com/files/Procdump.zip' -OutFile $archive
        Expand-Archive -LiteralPath $archive -DestinationPath (Split-Path $procDump) -Force
    }
    $signature = Get-AuthenticodeSignature -LiteralPath $procDump
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') {
        throw 'ProcDump must have a valid Microsoft signature.'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $probeRoot 'pubspec.yaml'))) {
        & flutter create --platforms=windows --empty --project-name=flutter_gpu_probe --no-pub $probeRoot
        if ($LASTEXITCODE -ne 0) { throw 'flutter create failed' }
    }
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'gpu_driver_probe.dart') -Destination (Join-Path $probeRoot 'lib\main.dart')
    $runner = Join-Path $probeRoot 'windows\runner\main.cpp'
    $native = [IO.File]::ReadAllText($runner)
    if ($native -notmatch 'GPU_DIAGNOSTICS_RENDERER') {
        $native = $native.Replace('flutter::DartProject project(L"data");', @'
flutter::DartProject project(L"data");
  // GPU_DIAGNOSTICS_RENDERER: explicit, reproducible renderer selection.
  project.set_impeller_switch(flutter::ImpellerSwitch::Disabled);
'@)
        $native = $native.Replace('Win32Window::Size size(1280, 720);', 'Win32Window::Size size(560, 440);')
        $native = $native.Replace('Win32Window::Point origin(10, 10);', 'Win32Window::Point origin(20, 60);')
        $native = $native.Replace('L"flutter_gpu_probe", origin', 'L"GPU probe - Skia", origin')
    }
    # Update any generated probe left from the initial two-renderer preparation.
    $native = [regex]::Replace($native, '(?s)  const bool impeller = .*?flutter::ImpellerSwitch::Disabled\);',
        '  project.set_impeller_switch(flutter::ImpellerSwitch::Disabled);')
    $native = $native.Replace('origin(impeller ? 600 : 20, 60)', 'origin(20, 60)')
    $native = $native.Replace('impeller ? L"GPU probe - Impeller" : L"GPU probe - Skia", origin', 'L"GPU probe - Skia", origin')
    [IO.File]::WriteAllText($runner, $native, $utf8)
    Push-Location -LiteralPath $probeRoot
    try {
        # Profile retains Dart VM inspection and frame timings with AOT execution.
        & flutter build windows --profile
        if ($LASTEXITCODE -ne 0) { throw 'Probe build failed' }
    } finally { Pop-Location }
    Write-Output "READY: $probeExe"
    return
}

if ($Mode -eq 'Start') {
    if (-not (Test-Path -LiteralPath $probeExe)) { throw 'Run -Mode Prepare first.' }
    $SessionPath = Join-Path $diagnosticRoot ('sessions\' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    New-Item -ItemType Directory -Path $SessionPath -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $diagnosticRoot 'latest-session.txt'), $SessionPath, $utf8)
    Write-JsonFile (Join-Path $SessionPath 'session.json') @{ startedUtc = [DateTime]::UtcNow.ToString('o'); project = $projectRoot }
    $processes = @()
    $oldDirectory = $env:GPU_DIAGNOSTICS_DIR
    $oldEngineSwitches = $env:FLUTTER_ENGINE_SWITCHES
    try {
        $env:GPU_DIAGNOSTICS_DIR = $SessionPath
        $env:FLUTTER_ENGINE_SWITCHES = '0'
        foreach ($renderer in @('skia')) {
            # This is an interactive diagnostic window the user needs to see.
            $p = Start-Process -FilePath $probeExe -WorkingDirectory (Split-Path $probeExe) -PassThru -WindowStyle Normal `
                -RedirectStandardOutput (Join-Path $SessionPath "$renderer-stdout.log") -RedirectStandardError (Join-Path $SessionPath "$renderer-stderr.log")
            $processes += @{ label = $renderer; processId = $p.Id; path = $probeExe; startedUtc = $p.StartTime.ToUniversalTime().ToString('o') }
        }
    } finally {
        $env:GPU_DIAGNOSTICS_DIR = $oldDirectory
        $env:FLUTTER_ENGINE_SWITCHES = $oldEngineSwitches
    }
    if ($AppPath) {
        $resolvedApp = (Resolve-Path -LiteralPath $AppPath).Path
        $p = Start-Process -FilePath $resolvedApp -WorkingDirectory (Split-Path $resolvedApp) -PassThru -WindowStyle Normal `
            -RedirectStandardOutput (Join-Path $SessionPath 'app-stdout.log') -RedirectStandardError (Join-Path $SessionPath 'app-stderr.log')
        $processes += @{ label = 'overlay'; processId = $p.Id; path = $resolvedApp; startedUtc = $p.StartTime.ToUniversalTime().ToString('o') }
    }
    Write-JsonFile (Join-Path $SessionPath 'processes.json') $processes
    Save-Environment 'before'
    & flutter --version --machine | Set-Content -LiteralPath (Join-Path $SessionPath 'flutter-version.json') -Encoding utf8
    & git -C $projectRoot rev-parse HEAD | Set-Content -LiteralPath (Join-Path $SessionPath 'git-head.txt') -Encoding utf8
    & git -C $projectRoot diff --stat | Set-Content -LiteralPath (Join-Path $SessionPath 'git-diff-stat.txt') -Encoding utf8
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'gpu_driver_probe.dart') -Destination $SessionPath
    Copy-Item -LiteralPath (Join-Path $probeRoot 'windows\runner\main.cpp') -Destination (Join-Path $SessionPath 'probe-runner.cpp')
    foreach ($build in @('windows-x64-profile', 'windows-x64-release')) {
        $flutterCommand = (Get-Command flutter).Source
        $flutterRoot = Split-Path (Split-Path $flutterCommand)
        $engineDir = Join-Path $flutterRoot "bin\cache\artifacts\engine\$build"
        Get-ChildItem -LiteralPath $engineDir -Filter '*.dll' -File -ErrorAction SilentlyContinue |
            Get-FileHash -Algorithm SHA256 | Format-Table -AutoSize |
            Out-String -Width 500 | Set-Content -LiteralPath (Join-Path $SessionPath "$build-hashes.txt") -Encoding utf8
    }
    $shellPath = (Get-Process -Id $PID).Path
    $watchArgs = @('-NoProfile', '-File', ('"' + $PSCommandPath + '"'), '-Mode', 'Watch', '-SessionPath', ('"' + $SessionPath + '"'))
    $watcher = Start-Process -FilePath $shellPath -ArgumentList $watchArgs -PassThru -WindowStyle Hidden `
        -RedirectStandardOutput (Join-Path $SessionPath 'watch-stdout.log') -RedirectStandardError (Join-Path $SessionPath 'watch-stderr.log')
    [IO.File]::WriteAllText((Join-Path $SessionPath 'watcher-pid.txt'), [string]$watcher.Id, $utf8)
    Add-Marker 'session-started'
    Write-Output "STARTED: $SessionPath"
    Write-Output 'Check the moving Skia arrow, then record a baseline with -Mode Capture -DumpCount 1.'
    return
}

if (-not $SessionPath) {
    $latest = Join-Path $diagnosticRoot 'latest-session.txt'
    if (-not (Test-Path -LiteralPath $latest)) { throw 'No session. Run -Mode Start first.' }
    $SessionPath = [IO.File]::ReadAllText($latest).Trim()
}
if (-not (Test-Path -LiteralPath (Join-Path $SessionPath 'session.json'))) { throw 'Invalid diagnostics session.' }

if ($Mode -eq 'Mark') { Add-Marker $Note; Write-Output "MARKED: $Note"; return }
if ($Mode -eq 'Stop') {
    [IO.File]::WriteAllText((Join-Path $SessionPath 'stop-monitor'), '', $utf8)
    Add-Marker 'monitor-stop-requested'
    Write-Output 'Monitor stopped. Application and probe windows remain open.'
    return
}
if ($Mode -eq 'Status') {
    Write-Output "SESSION: $SessionPath"
    Get-Targets | Select-Object Id, ProcessName, Responding, CPU, WorkingSet64, Path | Format-Table -AutoSize
    foreach ($renderer in @('skia')) {
        $heartbeat = Join-Path $SessionPath "$renderer-heartbeat.jsonl"
        if (Test-Path -LiteralPath $heartbeat) { Get-Content -LiteralPath $heartbeat -Tail 1 }
        else { Write-Warning "No heartbeat for $renderer" }
    }
    return
}
if ($Mode -eq 'Watch') {
    Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class GpuDiagnosticWindow {
  [DllImport("user32.dll", SetLastError=true)]
  public static extern IntPtr SendMessageTimeout(IntPtr hwnd, uint msg, UIntPtr wp, IntPtr lp, uint flags, uint timeout, out UIntPtr result);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hwnd);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
}
'@
    $deadline = [DateTime]::UtcNow.AddHours(2)
    while ([DateTime]::UtcNow -lt $deadline -and -not (Test-Path -LiteralPath (Join-Path $SessionPath 'stop-monitor'))) {
        $samples = @(foreach ($p in Get-Targets) {
            $p.Refresh()
            $hwnd = $p.MainWindowHandle
            $reply = [UIntPtr]::Zero
            $responsive = if ($hwnd -ne [IntPtr]::Zero) {
                [GpuDiagnosticWindow]::SendMessageTimeout($hwnd, 0, [UIntPtr]::Zero, [IntPtr]::Zero, 2, 200, [ref]$reply) -ne [IntPtr]::Zero
            } else { $null }
            @{ utc = [DateTime]::UtcNow.ToString('o'); processId = $p.Id; name = $p.ProcessName;
                wmNullResponded = $responsive; window = $hwnd.ToInt64(); minimized = [GpuDiagnosticWindow]::IsIconic($hwnd);
                visible = [GpuDiagnosticWindow]::IsWindowVisible($hwnd); cpuSeconds = $p.CPU; workingSet = $p.WorkingSet64 }
        })
        foreach ($sample in $samples) {
            [IO.File]::AppendAllText((Join-Path $SessionPath 'process-samples.jsonl'), (($sample | ConvertTo-Json -Compress) + "`n"), $utf8)
        }
        if ($samples.Count -eq 0) { break }
        Start-Sleep -Seconds 1
    }
    return
}
if ($Mode -eq 'Capture') {
    if (-not (Test-Path -LiteralPath $procDump)) { throw 'ProcDump is missing. Run -Mode Prepare first.' }
    $targets = @(Get-Targets)
    if (-not $targets.Count) { throw 'No live target processes found.' }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $captureRoot = Join-Path $SessionPath "capture-$stamp"
    New-Item -ItemType Directory -Path $captureRoot | Out-Null
    Add-Marker "capture-start $stamp $Note"
    Save-Environment "capture-$stamp"
    foreach ($p in $targets) {
        $targetRoot = Join-Path $captureRoot ([string]$p.Id)
        New-Item -ItemType Directory -Path $targetRoot | Out-Null
        try {
            $modules = @($p.Modules | Select-Object ModuleName, FileName, BaseAddress, ModuleMemorySize, @{n='Version';e={$_.FileVersionInfo.FileVersion}})
            Write-JsonFile (Join-Path $targetRoot 'modules.json') $modules
            # Preserve exact application symbols before another build overwrites them.
            Get-ChildItem -LiteralPath (Split-Path $p.Path) -Filter '*.pdb' -File |
                Copy-Item -Destination $targetRoot
        } catch { $_ | Out-String | Set-Content -LiteralPath (Join-Path $targetRoot 'modules-error.txt') }
    }
    for ($index = 1; $index -le $DumpCount; $index++) {
        foreach ($p in $targets) {
            $dumpPath = Join-Path $captureRoot ($p.Id.ToString() + "\sample-$index.dmp")
            $dumpOutput = (& $procDump -accepteula -ma $p.Id $dumpPath 2>&1 | Out-String).Replace([string][char]0, '')
            $dumpExitCode = $LASTEXITCODE
            $dumpLog = Join-Path (Split-Path $dumpPath) "sample-$index-procdump.log"
            [IO.File]::WriteAllText($dumpLog, $dumpOutput, $utf8)
            # ProcDump's completion report and the artifact are the success signal;
            # this installed version can return a nonzero code after writing a dump.
            if ($dumpOutput -notmatch 'Dump 1 complete:' -or -not (Test-Path -LiteralPath $dumpPath)) {
                throw "Dump failed for PID $($p.Id), exit $dumpExitCode. See $dumpLog"
            }
            $stream = [IO.File]::OpenRead($dumpPath)
            try {
                $reader = [IO.BinaryReader]::new($stream)
                if ($stream.Length -lt 32 -or $reader.ReadUInt32() -ne 0x504d444d) { throw "Invalid dump: $dumpPath" }
            } finally { $stream.Dispose() }
            Write-Output "DUMP: PID $($p.Id), sample $index, $([math]::Round((Get-Item -LiteralPath $dumpPath).Length / 1MB)) MiB (tool exit $dumpExitCode)"
        }
        if ($index -lt $DumpCount) { Start-Sleep -Seconds 5 }
    }
    $startedValue = (Get-Content -LiteralPath (Join-Path $SessionPath 'session.json') -Raw | ConvertFrom-Json).startedUtc
    $started = if ($startedValue -is [DateTime]) {
        $startedValue.ToLocalTime()
    } else {
        [DateTime]::Parse($startedValue, [Globalization.CultureInfo]::InvariantCulture,
            [Globalization.DateTimeStyles]::RoundtripKind).ToLocalTime()
    }
    foreach ($logName in @('System', 'Application')) {
        try {
            $events = @(Get-WinEvent -FilterHashtable @{ LogName = $logName; StartTime = $started } -ErrorAction Stop |
                Where-Object { $_.ProviderName -match 'Display|nvlddmkm|igfx|Dxg|Dwm|Kernel-PnP|UserPnp|Application Hang|Application Error|Windows Error Reporting' } |
                Select-Object TimeCreated, Id, ProviderName, LevelDisplayName, Message)
            Write-JsonFile (Join-Path $captureRoot "$logName-events.json") $events
        } catch { $_ | Out-String | Set-Content -LiteralPath (Join-Path $captureRoot "$logName-events-status.txt") }
    }
    Add-Marker "capture-finished $stamp"
    Write-Output "CAPTURED: $captureRoot"
}
