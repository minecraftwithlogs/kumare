$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
function Invoke-Checked {
    param([string]$Tool, [string[]]$Arguments)
    & $Tool @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Tool failed ($LASTEXITCODE)" }
}
foreach ($tool in 'cargo.exe','rustc.exe','qmake.exe','windeployqt.exe','cl.exe','nmake.exe') {
    Get-Command $tool -ErrorAction Stop | Out-Null
}
if ((& rustc.exe -vV) -notcontains 'host: x86_64-pc-windows-msvc') {
    throw 'Use an x86_64-pc-windows-msvc Rust toolchain.'
}
$qtVersion = [version](& qmake.exe -query QT_VERSION)
if ($qtVersion.Major -ne 6 -or $qtVersion.Minor -lt 9) { throw 'Qt 6.9+ MSVC x64 required' }
$work = Join-Path $PSScriptRoot ('build-' + [guid]::NewGuid().ToString('N'))
$stage = Join-Path $work 'Kumare'
$qtBuild = Join-Path $work 'qt'
New-Item $stage,$qtBuild -ItemType Directory -Force | Out-Null
$env:CARGO_TARGET_DIR = Join-Path $PSScriptRoot 'backend\target'
Invoke-Checked 'cargo.exe' @('test','--manifest-path','backend\Cargo.toml','--release')
Invoke-Checked 'cargo.exe' @('build','--manifest-path','backend\Cargo.toml','--release','--locked')
Push-Location $qtBuild
try {
    Invoke-Checked 'qmake.exe' @('-spec','win32-msvc',(Join-Path $PSScriptRoot 'host\host.pro'),'CONFIG+=release')
    Invoke-Checked 'nmake.exe' @('/NOLOGO')
} finally { Pop-Location }
$hostDll = Get-ChildItem -Path $qtBuild -Recurse -Filter KumareQt.dll | Select-Object -First 1
if (!$hostDll) { throw 'Missing KumareQt.dll' }
Copy-Item 'ui\*' -Destination $stage -Recurse
# The repository stores the large icon font compressed. Restore it in the packaged app.
$font = Join-Path $stage 'art\fonts\MaterialSymbolsRounded.ttf'
if (!(Test-Path $font)) {
    $source = [IO.File]::OpenRead("$font.gz")
    try {
        $gzip = [IO.Compression.GZipStream]::new($source, [IO.Compression.CompressionMode]::Decompress)
        try {
            $output = [IO.File]::Create($font)
            try { $gzip.CopyTo($output) } finally { $output.Dispose() }
        } finally { $gzip.Dispose() }
    } finally { $source.Dispose() }
}
if (Test-Path "$font.gz") { Remove-Item "$font.gz" -Force }

Copy-Item $hostDll.FullName -Destination $stage
Copy-Item 'backend\target\release\kumare.exe' -Destination (Join-Path $stage 'Kumare.exe')
Copy-Item 'RUN.txt' -Destination (Join-Path $stage 'START.txt')
Invoke-Checked 'windeployqt.exe' @('--release','--compiler-runtime','--qmldir',(Join-Path $PSScriptRoot 'ui'),'--dir',$stage,(Join-Path $stage 'KumareQt.dll'))
$qtPlugins = (& qmake.exe -query QT_INSTALL_PLUGINS).Trim()
$offscreen = Join-Path $qtPlugins 'platforms\qoffscreen.dll'
if (Test-Path $offscreen) { Copy-Item $offscreen "$stage\platforms\qoffscreen.dll" -Force }
foreach ($file in 'Qt6Core.dll','Qt6Gui.dll','Qt6Qml.dll','platforms\qwindows.dll','bootstrap\KumareStart.class','shell.qml') {
    if (!(Test-Path (Join-Path $stage $file))) { throw "Missing $file" }
}
$previous = @{}
foreach ($key in 'LOCALAPPDATA','PATH','QT_PLUGIN_PATH','QML_IMPORT_PATH','QML2_IMPORT_PATH','QT_QPA_PLATFORM','QT_QUICK_BACKEND') {
    $previous[$key] = [Environment]::GetEnvironmentVariable($key)
}
try {
    $env:LOCALAPPDATA = Join-Path $work 'test-data'
    $env:PATH = "$env:SystemRoot\System32;$env:SystemRoot"
    $env:QT_PLUGIN_PATH = $null
    $env:QML_IMPORT_PATH = $null
    $env:QML2_IMPORT_PATH = $null
    $env:QT_QPA_PLATFORM = if (Test-Path "$stage\platforms\qoffscreen.dll") { 'offscreen' } else { 'windows' }
    $env:QT_QUICK_BACKEND = 'software'
    $process = Start-Process -FilePath (Join-Path $stage 'Kumare.exe') -ArgumentList '--check-ui' -PassThru -WorkingDirectory $stage
    if (!$process.WaitForExit(30000)) { $process.Kill(); throw 'Qt UI test timed out' }
    if ($process.ExitCode -ne 0) { throw "Qt UI test failed ($($process.ExitCode))" }
} finally {
    foreach ($key in $previous.Keys) { [Environment]::SetEnvironmentVariable($key,$previous[$key]) }
}
$dest = Join-Path $PSScriptRoot 'dist'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
if (Test-Path "$dest\Kumare") {
    Move-Item "$dest\Kumare" (Join-Path $work 'previous')
}
Move-Item $stage "$dest\Kumare"
$zip = "$dest\Kumare-Rust-Windows-x64.zip"
Compress-Archive -Path "$dest\Kumare" -DestinationPath $zip -Force
Get-FileHash $zip -Algorithm SHA256
