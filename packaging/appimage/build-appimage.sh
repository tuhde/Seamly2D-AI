#!/bin/sh
# Builds the AppImage of Seamly2D with the MCP server and the MCP panel. Needs qmake (Qt 6), linuxdeploy and
# linuxdeploy-plugin-qt on the PATH. The Claude shell panel is not in it (QTermWidget for Qt 6 is not available on
# the old distribution that keeps the AppImage runnable everywhere); the .deb has it.
# Usage: SRC=path/to/Seamly2D VERSION=2026.12.29.1930 packaging/appimage/build-appimage.sh. Result in dist/.
set -eu
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
SRC=$(cd "${SRC:-$ROOT/seamly2d}" && pwd)
VERSION=${VERSION:-0.0.0.0}
BUILD=$ROOT/build-appimage

rm -rf "$BUILD"
mkdir -p "$BUILD/obj" "$ROOT/dist"
(cd "$SRC" && bash scripts/version.sh "$VERSION")
cd "$BUILD/obj"
qmake "$SRC/Seamly2D.pro" PREFIX=/usr CONFIG+=release CONFIG+=noTests CONFIG+=with_mcp
make -j"$(nproc)"
make install INSTALL_ROOT="$BUILD/AppDir"

cp /usr/bin/pdftops "$BUILD/AppDir/usr/bin"
mkdir -p "$BUILD/AppDir/usr/share/X11/xkb"
cp -r /usr/share/X11/xkb/* "$BUILD/AppDir/usr/share/X11/xkb"

cd "$BUILD"
export OUTPUT="$ROOT/dist/Seamly2D-AI-${VERSION}-x86_64.AppImage"   # linuxdeploy names the AppImage after this
linuxdeploy-x86_64.AppImage --appdir AppDir --desktop-file "$SRC/dist/seamly2d.desktop" --plugin qt --output appimage
