#!/bin/sh
# Builds a .deb of Seamly2D with the MCP server and the Claude panels for the distribution it runs on.
# Usage: SRC=path/to/Seamly2D VERSION=2026.12.29.1930 SUFFIX=debian13 packaging/deb/build-deb.sh
# Result in dist/. SRC is the checkout of the Seamly2D branch to build (default: ../seamly2d).
set -eu
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
SRC=$(cd "${SRC:-$ROOT/seamly2d}" && pwd)
VERSION=${VERSION:-0.0.0.0}
SUFFIX=${SUFFIX:-local}
ARCH=$(dpkg --print-architecture)
BUILD=$ROOT/build-deb
STAGE=$BUILD/stage

rm -rf "$BUILD"
mkdir -p "$BUILD/obj" "$BUILD/shlibs/debian" "$STAGE/DEBIAN" "$ROOT/dist"
(cd "$SRC" && bash scripts/version.sh "$VERSION")
cd "$BUILD/obj"
qmake6 "$SRC/Seamly2D.pro" PREFIX=/usr CONFIG+=release CONFIG+=noTests CONFIG+=with_mcp
make -j"$(nproc)"
make install INSTALL_ROOT="$STAGE"
strip "$STAGE"/usr/bin/*
install -Dm644 "$SRC/LICENSE.md" "$STAGE/usr/share/doc/seamly2d-ai/copyright"

# The Claude shell panel is only built when QTermWidget was found; a package without it would be a different product.
if ! strings "$STAGE/usr/bin/seamly2d" | grep -q 'Claude shell'; then
    echo "The Claude shell panel was not built (QTermWidget missing)." >&2
    exit 1
fi

# Library dependencies, as this distribution names them (dpkg-shlibdeps wants a debian/control to exist)
cd "$BUILD/shlibs"
printf 'Source: seamly2d-ai\n\nPackage: seamly2d-ai\nArchitecture: any\n' > debian/control
DEPENDS=$(dpkg-shlibdeps -O "$STAGE"/usr/bin/* | sed -n 's/^shlibs:Depends=//p')
test -n "$DEPENDS"

cat > "$STAGE/DEBIAN/control" <<CONTROL
Package: seamly2d-ai
Version: $VERSION
Architecture: $ARCH
Maintainer: tuhde <tuhde@users.noreply.github.com>
Section: graphics
Priority: optional
Installed-Size: $(du -sk "$STAGE/usr" | cut -f1)
Depends: $DEPENDS
Recommends: poppler-utils, qt6-wayland
Conflicts: seamly2d
Provides: seamly2d
Homepage: https://github.com/tuhde/Seamly2D-AI
Description: Seamly2D pattern making with the MCP server and Claude panels
 Seamly2D with an optional, local MCP server that lets an AI assistant draw and
 edit patterns in the open window, the MCP panel and a Claude shell panel.
 The server is off until it is switched on in the program.
CONTROL
fakeroot dpkg-deb --build "$STAGE" "$ROOT/dist/seamly2d-ai_${VERSION}_${SUFFIX}_${ARCH}.deb"
