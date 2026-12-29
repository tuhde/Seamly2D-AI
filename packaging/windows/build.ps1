# Builds the Windows installer of Seamly2D with the MCP server and the MCP panel (x64, not signed).
# Run in an MSVC developer shell with qmake (Qt 6), nmake, bash, perl and makensis on the PATH.
# Usage: $env:SRC = 'path\to\Seamly2D'; $env:VERSION = '2026.12.29.1930'; packaging\windows\build.ps1. Result in dist\.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$src = if ($env:SRC) { (Resolve-Path $env:SRC).Path } else { (Resolve-Path "$root\seamly2d").Path }
$version = if ($env:VERSION) { $env:VERSION } else { '0.0.0.0' }
$build = "$root\build-windows"
$stage = "$build\stage"

Remove-Item -Recurse -Force $build -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force "$build\obj", $stage, "$root\dist" | Out-Null

Push-Location $src
bash scripts/version.sh $version
Pop-Location

Set-Location "$build\obj"
qmake "$src\Seamly2D.pro" -config release CONFIG+=noTests CONFIG+=with_mcp
nmake

# the post-link step of each program ran windeployqt next to it, as in the upstream CI
Copy-Item "$build\obj\src\app\seamly2d\bin\*" $stage -Recurse
Copy-Item "$build\obj\src\app\seamlyme\bin\*" $stage -Recurse -Force

Set-Location $root
makensis "/DSEAMLY_INSTALLER_STAGE=$stage" "$src\dist\seamly2d-installer.nsi"
Move-Item "$stage\Seamly2D-installer.exe" "$root\dist\Seamly2D-AI-$version-windows-x64-setup.exe" -Force
