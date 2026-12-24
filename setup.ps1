# One-click setup for fframes-starter-kit (Windows PowerShell).
# Stages everything into .deps/ relative to this file; never writes global env vars.
# Usage: .\setup.ps1 [-Verify] [-Smoke] [-UseSystemRust] [-InstallPrereqs]

[CmdletBinding()]
param(
    [switch]$Verify,
    [switch]$Smoke,
    [switch]$UseSystemRust,
    [switch]$InstallPrereqs
)

$ErrorActionPreference = 'Stop'
$KitRoot = $PSScriptRoot
$Deps = Join-Path $KitRoot '.deps'
. (Join-Path $KitRoot 'env.ps1')

function Test-FileReady([string]$Path, [long]$MinBytes = 1) {
    return (Test-Path -LiteralPath $Path -PathType Leaf) -and ((Get-Item -LiteralPath $Path).Length -ge $MinBytes)
}

function Test-CargoReady {
    $cargo = Join-Path $script:Deps 'cargo\bin\cargo.exe'
    if (-not (Test-Path -LiteralPath $cargo -PathType Leaf)) { return $false }
    & $cargo --version 2>$null | Out-Null
    return $LASTEXITCODE -eq 0
}

function Get-TargetTriple {
    $arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
    if ($arch -eq 'Arm64') { return 'aarch64-pc-windows-msvc' }
    return 'x86_64-pc-windows-msvc'
}

function Invoke-Fetch([string]$Url, [string]$Dest) {
    if (Test-FileReady $Dest) { return }
    $parent = Split-Path -Parent $Dest
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
    Write-Host "Downloading $Url" -ForegroundColor Cyan
    & curl.exe --fail --location --silent --show-error --retry 3 -o $Dest $Url
    if ($LASTEXITCODE -ne 0 -or -not (Test-FileReady $Dest)) {
        throw "Download failed: $Url"
    }
}

$Target = Get-TargetTriple
$Toolchain = '1.100.1'
$SkiaTag = '0.153.3'
$SkiaKey = 'b7f043e0b1e2a850e702'
$FfmpegRelease = 'autobuild-2026-10-31-12-59'

$SkiaAsset = switch ($Target) {
    'x86_64-pc-windows-msvc'  { 'skia-binaries-b7f043e0b1e2a850e702-x86_64-pc-windows-msvc-ganesh-jpegd-jpege-pdf-svg-textlayout-vulkan-webpd-webpe.tar.gz' }
    'aarch64-pc-windows-msvc' { 'skia-binaries-b7f043e0b1e2a850e702-aarch64-pc-windows-msvc-ganesh-jpegd-jpege-pdf-svg-textlayout-vulkan-webpd-webpe.tar.gz' }
}
$SkiaArchive = Join-Path $Deps "skia\$SkiaTag\$SkiaAsset"

$FfmpegAsset = if ($Target -eq 'aarch64-pc-windows-msvc') {
    'ffmpeg-n9.0.2-39-g7adfbe40dc-winarm64-gpl-shared-9.0.zip'
} else {
    'ffmpeg-n9.0.2-39-g7adfbe40dc-win64-gpl-shared-9.0.zip'
}
$FfmpegZip = Join-Path $Deps $FfmpegAsset

if ($Verify) {
    $checks = @(
        @{ Name = 'skill'; Ok = (Test-Path (Join-Path $KitRoot '.agents\skills\fframes-video\SKILL.md')) },
        @{ Name = "cargo ($Toolchain)"; Ok = (Test-CargoReady) },
        @{ Name = 'cargo-fframes'; Ok = (Test-FileReady (Join-Path $Deps 'bin\cargo-fframes.exe')) },
        @{ Name = 'FFmpeg headers + import lib'; Ok = ((Test-Path (Join-Path $Env:FFMPEG_DIR 'include\libavcodec\avcodec.h')) -and (Test-Path (Join-Path $Env:FFMPEG_DIR 'lib\avcodec.lib'))) },
        @{ Name = 'FFmpeg DLL on PATH'; Ok = (Test-FileReady (Join-Path $Env:FFMPEG_DIR 'bin\avcodec-63.dll')) },
        @{ Name = 'LLVM libclang.dll'; Ok = (Test-FileReady 'C:\Program Files\LLVM\bin\libclang.dll') },
        @{ Name = 'Skia prebuilt archive'; Ok = (Test-FileReady $SkiaArchive 1000000) }
    )
    $failed = 0
    foreach ($c in $checks) {
        if ($c.Ok) { Write-Host "OK   $($c.Name)" -ForegroundColor Green }
        else { Write-Host "MISS $($c.Name)" -ForegroundColor Red; $failed++ }
    }
    if ($failed -gt 0) { throw "$failed check(s) failed. Run .\setup.ps1 first." }
    Write-Host 'All checks passed.' -ForegroundColor Green
} else {
    # 1. Rust toolchain inside .deps/ (no global rustup / PATH changes)
    if (-not $UseSystemRust -and -not (Test-CargoReady)) {
        $RustupInit = Join-Path $Deps 'rustup-init.exe'
        Invoke-Fetch "https://static.rust-lang.org/rustup/dist/$Target/rustup-init.exe" $RustupInit
        Write-Host 'Bootstrapping rustup into .deps/' -ForegroundColor Cyan
        & $RustupInit --no-modify-path -y --default-toolchain none
        if ($LASTEXITCODE -ne 0) { throw 'rustup-init failed' }
        & (Join-Path $Deps 'cargo\bin\rustup.exe') toolchain install $Toolchain --profile minimal
        if ($LASTEXITCODE -ne 0) { throw 'rustup toolchain install failed' }
        & (Join-Path $Deps 'cargo\bin\rustup.exe') default $Toolchain
        if ($LASTEXITCODE -ne 0) { throw 'rustup default failed' }
    }

    # 2. OS-level prerequisites (cannot be relocated into the repo)
    $Vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path $Vswhere)) { Write-Host 'WARN MSVC Build Tools not detected; install Visual Studio Build Tools (C++ workload).' -ForegroundColor Yellow }
    if (-not (Test-FileReady 'C:\Program Files\LLVM\bin\libclang.dll')) {
        if ($InstallPrereqs -and (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
            Write-Host 'Installing LLVM.LLVM via winget...' -ForegroundColor Cyan
            winget install LLVM.LLVM -e --accept-source-agreements --accept-package-agreements
        } else {
            Write-Host 'WARN LLVM/libclang missing; run: winget install LLVM.LLVM (or .\setup.ps1 -InstallPrereqs)' -ForegroundColor Yellow
        }
    }

    # 3. FFmpeg 9.0 shared (Windows links an external FFmpeg)
    if (-not ((Test-Path (Join-Path $Env:FFMPEG_DIR 'include\libavcodec\avcodec.h')) -and (Test-Path (Join-Path $Env:FFMPEG_DIR 'lib\avcodec.lib')))) {
        Invoke-Fetch "https://github.com/BtbN/FFmpeg-Builds/releases/download/$FfmpegRelease/$FfmpegAsset" $FfmpegZip
        $Tmp = Join-Path $Deps '.tmp-ffmpeg'
        if (Test-Path $Tmp) { Remove-Item -Recurse -Force $Tmp }
        New-Item -ItemType Directory -Force -Path $Tmp | Out-Null
        Write-Host 'Extracting FFmpeg...' -ForegroundColor Cyan
        Expand-Archive -LiteralPath $FfmpegZip -DestinationPath $Tmp -Force
        $Inner = Get-ChildItem -LiteralPath $Tmp -Directory | Select-Object -First 1
        if (Test-Path $Env:FFMPEG_DIR) { Remove-Item -Recurse -Force $Env:FFMPEG_DIR }
        Move-Item -LiteralPath $Inner.FullName -Destination $Env:FFMPEG_DIR
        Remove-Item -Recurse -Force $Tmp
        Remove-Item -Force $FfmpegZip
    }

    # 4. Skia prebuilt archive matching skia-bindings 0.153.3
    Invoke-Fetch "https://github.com/rust-skia/skia-binaries/releases/download/$SkiaTag/$SkiaAsset" $SkiaArchive

    # 5. cargo-fframes into .deps/bin (config.toml sets [install] root)
    if (-not (Test-FileReady (Join-Path $Deps 'bin\cargo-fframes.exe'))) {
        Write-Host 'Installing cargo-fframes into .deps/bin...' -ForegroundColor Cyan
        & cargo install cargo-fframes --version 1.5.0 --locked
        if ($LASTEXITCODE -ne 0) { throw 'cargo install cargo-fframes failed' }
    }

    Write-Host 'Setup complete. Activate with: . .\env.ps1' -ForegroundColor Green
}

if ($Smoke) {
    $SmokeDir = Join-Path $KitRoot 'smoke-video'
    if (-not (Test-Path $SmokeDir)) {
        & cargo-fframes new smoke-video --yes
        if ($LASTEXITCODE -ne 0) { throw 'smoke: cargo fframes new failed' }
    }
    Push-Location $SmokeDir
    try {
        & cargo run --release -- timeline
        if ($LASTEXITCODE -ne 0) { throw 'smoke: timeline failed' }
        & cargo run --release -- inspect
        if ($LASTEXITCODE -ne 0) { throw 'smoke: inspect failed' }
        & cargo run --release -- render -o out.mp4
        if ($LASTEXITCODE -ne 0) { throw 'smoke: render failed' }
    } finally { Pop-Location }
    Write-Host 'Smoke test passed.' -ForegroundColor Green
}
