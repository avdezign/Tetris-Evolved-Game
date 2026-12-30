#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
HTML_SOURCE="$ROOT_DIR/Tetris_Evolved.html"
APP_BUNDLE="$ROOT_DIR/Tetris Evolved.app"
STAGE_BUNDLE="/tmp/tetris_evolved_stage/Tetris Evolved.app"
CONTENTS="$STAGE_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"
BUILD_TMP="/tmp/tetris_evolved_build_tmp"

if [[ ! -f "$HTML_SOURCE" ]]; then
  echo "Error: Shared game engine not found at $HTML_SOURCE" >&2
  exit 1
fi

echo "==> Preparing staged bundle structure"
rm -rf "$STAGE_BUNDLE" "$BUILD_TMP"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$BUILD_TMP"

echo "==> Generating native macOS AppIcon.icns"
MODULE_CACHE="/tmp/tetris_evolved_swift_cache"
mkdir -p "$MODULE_CACHE"
export CLANG_MODULE_CACHE_PATH="$MODULE_CACHE"
export SWIFT_MODULECACHE_PATH="$MODULE_CACHE"
swift -module-cache-path "$MODULE_CACHE" "$SCRIPT_DIR/generate_icon.swift" "$BUILD_TMP/AppIcon.iconset" "$BUILD_TMP/AppIcon_direct.icns"
if iconutil -c icns "$BUILD_TMP/AppIcon.iconset" -o "$RESOURCES_DIR/AppIcon.icns" 2>/dev/null; then
  echo "    Built AppIcon.icns via iconutil"
else
  cp "$BUILD_TMP/AppIcon_direct.icns" "$RESOURCES_DIR/AppIcon.icns"
  echo "    Built AppIcon.icns directly (all 10 Retina PNG sizes embedded)"
fi
# Also export a 512px preview PNG inside macos/
cp "$BUILD_TMP/AppIcon.iconset/icon_512x512.png" "$SCRIPT_DIR/AppIcon_preview.png"

echo "==> Packaging shared Tetris_Evolved.html and Info.plist"
cp "$HTML_SOURCE" "$RESOURCES_DIR/Tetris_Evolved.html"
cp "$SCRIPT_DIR/Resources/Info.plist" "$CONTENTS/Info.plist"

echo "==> Compiling native Swift macOS application (Universal arm64 + x86_64)"
SWIFT_FILES=(
  "$SCRIPT_DIR/Sources/StorageManager.swift"
  "$SCRIPT_DIR/Sources/MainWindowController.swift"
  "$SCRIPT_DIR/Sources/AppDelegate.swift"
  "$SCRIPT_DIR/Sources/main.swift"
)

if swiftc -O -module-cache-path "$MODULE_CACHE" -target arm64-apple-macosx12.0 -framework Cocoa -framework WebKit "${SWIFT_FILES[@]}" -o "$BUILD_TMP/TetrisEvolved_arm64" \
  && swiftc -O -module-cache-path "$MODULE_CACHE" -target x86_64-apple-macosx12.0 -framework Cocoa -framework WebKit "${SWIFT_FILES[@]}" -o "$BUILD_TMP/TetrisEvolved_x86_64"; then
  lipo -create "$BUILD_TMP/TetrisEvolved_arm64" "$BUILD_TMP/TetrisEvolved_x86_64" -output "$MACOS_DIR/TetrisEvolved"
  echo "    Built Universal Binary (arm64 + x86_64)"
else
  echo "    Falling back to host architecture build"
  swiftc -O -module-cache-path "$MODULE_CACHE" -framework Cocoa -framework WebKit "${SWIFT_FILES[@]}" -o "$MACOS_DIR/TetrisEvolved"
fi

echo "==> Ad-hoc code signing Tetris Evolved.app"
xattr -cr "$STAGE_BUNDLE"
codesign --force --deep --sign - "$STAGE_BUNDLE"
codesign --verify --deep --strict "$STAGE_BUNDLE"

echo "==> Installing bundle to $APP_BUNDLE"
rm -rf "$APP_BUNDLE"
ditto --norsrc "$STAGE_BUNDLE" "$APP_BUNDLE"
rm -rf "$BUILD_TMP" "/tmp/tetris_evolved_stage"

echo "==> Build succeeded: $APP_BUNDLE"
ls -la "$APP_BUNDLE/Contents" "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"
