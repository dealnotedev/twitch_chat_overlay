# Run from a Developer PowerShell or discover the installed MSVC tools.
$ErrorActionPreference = 'Stop'
$directory = Join-Path $PSScriptRoot '..\build\tray-check'
[void][IO.Directory]::CreateDirectory($directory)

$commands = @()
if (!(Get-Command cl.exe -ErrorAction SilentlyContinue) -or
    !(Get-Command rc.exe -ErrorAction SilentlyContinue)) {
    $vswhere = Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (!(Test-Path -LiteralPath $vswhere)) { throw 'Run in a Visual Studio Developer PowerShell.' }
    $vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if (!$vs) { throw 'Install the Visual Studio Desktop development with C++ workload.' }
    $commands += 'call "' + $vs + '\VC\Auxiliary\Build\vcvars64.bat"'
}

$commands += 'rc.exe /nologo /I..\..\windows\runner /fo tray.res ..\..\windows\runner\Runner.rc'
$commands += 'cl.exe /nologo /std:c++17 /EHsc /utf-8 /W4 /WX /DUNICODE /D_UNICODE /DNOMINMAX ' +
    '..\..\windows\runner\tests\overlay_tray_test.cpp tray.res user32.lib /Fe:overlay_tray_test.exe'

Push-Location -LiteralPath $directory
try {
    # Keep the MSVC environment local to the compiler process.
    & cmd.exe /d /c ($commands -join ' && ')
    if ($LASTEXITCODE -ne 0) { throw 'Could not compile the native tray test.' }
    & .\overlay_tray_test.exe
    if ($LASTEXITCODE -ne 0) { throw 'Native tray test failed.' }
} finally {
    Pop-Location
}
