#!/bin/bash
# Builds LastClipboard.app into ./build
# Usage: ./build.sh            (app only)
#        ./build.sh --dmg      (app + LastClipboard.dmg)
set -euo pipefail
cd "$(dirname "$0")"

VERSION="1.0.0"
BUILD="1"
APP="build/LastClipboard.app"

# Use full Xcode when it is installed but not selected.
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app/Contents/Developer ]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

echo "==> Compiling (Apple silicon + Intel)"
if swift build -c release --arch arm64 --arch x86_64 >/tmp/lastclipboard-build.log 2>&1; then
    BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/LastClipboard"
else
    echo "    Universal build failed, building for this Mac only (see /tmp/lastclipboard-build.log)"
    swift build -c release
    BIN="$(swift build -c release --show-bin-path)/LastClipboard"
fi

echo "==> Making icon"
mkdir -p build
if [ ! -f Resources/AppIcon.icns ] || [ Scripts/make_icon.swift -nt Resources/AppIcon.icns ]; then
    swift Scripts/make_icon.swift build/icon-1024.png
    SET="build/AppIcon.iconset"
    rm -rf "$SET" && mkdir -p "$SET"
    for s in 16 32 128 256 512; do
        sips -z $s $s build/icon-1024.png --out "$SET/icon_${s}x${s}.png" >/dev/null
        d=$((s * 2))
        sips -z $d $d build/icon-1024.png --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
    done
    iconutil -c icns "$SET" -o Resources/AppIcon.icns
    rm -rf "$SET"
fi

echo "==> Assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/LastClipboard"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD/" Resources/Info.plist > "$APP/Contents/Info.plist"

# Ad-hoc signature: free, no Apple account. macOS will still ask users to approve the app once.
codesign --force --sign - --identifier io.github.lastclipboard.LastClipboard "$APP"

if [ "${1:-}" = "--dmg" ]; then
    echo "==> Making build/LastClipboard.dmg"
    STAGE="build/dmg"
    rm -rf "$STAGE" build/LastClipboard.dmg
    mkdir -p "$STAGE"
    cp -R "$APP" "$STAGE/"
    ln -s /Applications "$STAGE/Applications"
    hdiutil create -volname "LastClipboard" -srcfolder "$STAGE" -ov -format UDZO build/LastClipboard.dmg >/dev/null
    rm -rf "$STAGE"
fi

echo "==> Done: $APP ($(du -sh "$APP" | cut -f1))"
