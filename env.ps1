# Activate the fframes-starter-kit environment in the CURRENT PowerShell session only.
# No setx, no profile edits, no absolute paths baked into the repo.
# Usage: . .\env.ps1

$KitRoot = $PSScriptRoot
$Deps = Join-Path $KitRoot '.deps'
$Env:RUSTUP_HOME = Join-Path $Deps 'rustup'
$Env:CARGO_HOME = Join-Path $Deps 'cargo'
$Env:CARGO_INSTALL_ROOT = $Deps
$Env:FFMPEG_DIR = Join-Path $Deps 'ffmpeg'
$Env:FFMPEG_BINARIES_CACHE = Join-Path $Deps 'ffmpeg-cache'
$Env:LIBCLANG_PATH = 'C:\Program Files\LLVM\bin'

# Put kit binaries before any system Rust/FFmpeg so DLLs resolve to the staged build.
$PathEntries = @(
    (Join-Path $Deps 'cargo\bin'),
    (Join-Path $Deps 'bin'),
    (Join-Path $Env:FFMPEG_DIR 'bin')
)
$Env:PATH = ($PathEntries + ($Env:PATH -split ';' | Where-Object { $_ -and ($PathEntries -notcontains $_) })) -join ';'

# Windows file:// URLs use exactly two slashes: file://E:/...
$RootUrl = ($KitRoot -replace '\\', '/').TrimEnd('/')
$Env:SKIA_BINARIES_URL = "file://$RootUrl/.deps/skia/{tag}/skia-binaries-{key}.tar.gz"
$Env:FFMPEG_BINARIES_URL = "file://$RootUrl/.deps/ffmpeg-cache/{tag}/ffmpeg-{key}.tar.gz"

Write-Host "fframes-starter-kit activated: $KitRoot" -ForegroundColor Green
