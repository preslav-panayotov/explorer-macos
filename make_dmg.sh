#!/bin/bash
# Builds dist/Explorer-<version>.dmg (or dist/Explorer-<version>-<arch>.dmg with --arch) + SHA-256.
# Uses only built-in macOS tools (hdiutil). Run ./build_app.sh first (release.sh does this for you).
# Usage: ./make_dmg.sh [--arch arm64|x86_64]
set -euo pipefail
cd "$(dirname "$0")"

ARCH=""
while [ $# -gt 0 ]; do
  case "$1" in
    --arch)
      [ $# -ge 2 ] || { echo "Missing value for --arch" >&2; exit 1; }
      ARCH="$2"
      shift 2
      ;;
    --arch=*)
      ARCH="${1#--arch=}"
      shift
      ;;
    -h|--help)
      echo "Usage: $0 [--arch arm64|x86_64]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

VERSION=$(tr -d '[:space:]' < VERSION)
APP=build/Explorer.app
if [ -n "$ARCH" ]; then
  case "$ARCH" in
    arm64|x86_64) ;;
    *) echo "Unsupported arch: $ARCH (expected arm64 or x86_64)" >&2; exit 1 ;;
  esac
  if [ ! -x "$APP/Contents/MacOS/Explorer" ] || [ "$(lipo -archs "$APP/Contents/MacOS/Explorer")" != "$ARCH" ]; then
    ./build_app.sh --arch "$ARCH"
  fi
  DMG_NAME="Explorer-$VERSION-$ARCH.dmg"
else
  [ -d "$APP" ] || ./build_app.sh
  DMG_NAME="Explorer-$VERSION.dmg"
fi

mkdir -p dist
DMG="dist/$DMG_NAME"
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT

cp -R "$APP" "$STAGE/Explorer.app"
ln -s /Applications "$STAGE/Applications"
cp uninstall.sh "$STAGE/Uninstall Explorer.command"
chmod +x "$STAGE/Uninstall Explorer.command"
cat > "$STAGE/Read Me.txt" <<TXT
Explorer $VERSION

1. Drag Explorer.app onto the Applications folder.
2. The first time you open it: right-click Explorer.app -> Open
   (the app is not notarized by Apple).
3. Optional: in Explorer choose  Explorer menu -> Install 'explorermac' Command...
   to open folders from Terminal:  explorermac /Users

To remove everything later: double-click "Uninstall Explorer.command" (right-click -> Open the first time),
or run:  brew uninstall --cask explorer-macos   (if you installed with Homebrew)

Source and docs: https://github.com/preslav-panayotov/explorer-macos
TXT

rm -f "$DMG"
hdiutil create -volname "Explorer $VERSION" -srcfolder "$STAGE" -ov -format UDZO -fs APFS "$DMG" >/dev/null
hdiutil verify "$DMG" >/dev/null
( cd dist && shasum -a 256 "$DMG_NAME" > "$DMG_NAME.sha256" )
echo "Created $DMG ($(du -h "$DMG" | cut -f1))"
cat "dist/$DMG_NAME.sha256"
