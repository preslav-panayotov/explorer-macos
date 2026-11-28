#!/bin/bash
# Builds a release Explorer.app into ./build
# Usage: ./build_app.sh [--arch arm64|x86_64]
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

BUILD_ARGS=(-c release)
if [ -n "$ARCH" ]; then
  case "$ARCH" in
    arm64|x86_64) BUILD_ARGS+=(--arch "$ARCH") ;;
    *) echo "Unsupported arch: $ARCH (expected arm64 or x86_64)" >&2; exit 1 ;;
  esac
fi

VERSION=$(tr -d '[:space:]' < VERSION)
swift build "${BUILD_ARGS[@]}"
BIN_DIR=$(swift build "${BUILD_ARGS[@]}" --show-bin-path)
APP=build/Explorer.app
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Explorer" "$APP/Contents/MacOS/Explorer"
cp Resources/explorermac "$APP/Contents/Resources/explorermac"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Explorer</string>
<key>CFBundleDisplayName</key><string>Explorer</string>
<key>CFBundleIdentifier</key><string>com.local.explorer</string>
<key>CFBundleExecutable</key><string>Explorer</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>CFBundleURLTypes</key><array><dict>
  <key>CFBundleURLName</key><string>Explorer</string>
  <key>CFBundleURLSchemes</key><array><string>explorermac</string></array>
</dict></array>
<key>CFBundleDocumentTypes</key><array><dict>
  <key>CFBundleTypeName</key><string>Folder</string>
  <key>CFBundleTypeRole</key><string>Viewer</string>
  <key>LSHandlerRank</key><string>None</string>
  <key>LSItemContentTypes</key><array><string>public.folder</string></array>
</dict></array>
</dict></plist>
PL
codesign --force --sign - "$APP"
echo "Built $APP ($(lipo -archs "$APP/Contents/MacOS/Explorer"))"
