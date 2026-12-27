# Package the starter kit into a per-platform release zip containing repo files + full .deps/.
# Usage: .\package.ps1 [-NoSetup]

[CmdletBinding()]
param([switch]$NoSetup)

$ErrorActionPreference = 'Stop'
$KitRoot = $PSScriptRoot
if (-not $NoSetup) { & (Join-Path $KitRoot 'setup.ps1') }

$arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
$Zip = Join-Path (Split-Path -Parent $KitRoot) "fframes-starter-kit-v1.5.0-windows-$($arch.ToString().ToLowerInvariant()).zip"

# tar preserves rustup's symlinks; Copy-Item/Copy-Archive dereferences them into duplicate 12MB copies.
$Excludes = @(
    '--exclude=./.git',
    '--exclude=./shared-target',
    '--exclude=./.deps/rustup-init.exe',
    '--exclude=./.deps/.tmp-ffmpeg',
    '--exclude=./.deps/cargo/registry',
    '--exclude=./projects/demo1/neon-tetra-laser-fframes',
    '--exclude=./projects/demo1/vo',
    '--exclude=./projects/demo1/*.mp4',
    '--exclude=./*.mp4',
    '--exclude=./strip.png',
    '--exclude=./.package-stage',
    '--exclude=./smoke-video'
)
if (Test-Path $Zip) { Remove-Item -Force $Zip }
& tar.exe -a -cf $Zip @Excludes -C $KitRoot .
if ($LASTEXITCODE -ne 0) { throw 'tar packaging failed' }
Write-Host "Created $Zip" -ForegroundColor Green
