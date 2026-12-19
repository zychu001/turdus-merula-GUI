#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
OUTPUT_DIR="${OUTPUT_DIR:-$PROJECT_DIR/dist}"
APP_PATH="$OUTPUT_DIR/Turdus Merula GUI.app"
BUILD_DIR="$OUTPUT_DIR/.build"
SOURCE="$SCRIPT_DIR/TurdusMerulaGUI.swift"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

if [[ "$(uname -s)" != "Darwin" ]]; then
  printf 'This script builds the native macOS app and must run on macOS.\n' >&2
  exit 2
fi
for tool in xcrun swiftc lipo codesign hdiutil; do
  command -v "$tool" >/dev/null || { printf 'Missing build tool: %s\n' "$tool" >&2; exit 2; }
done

mkdir -p "$BUILD_DIR" "$OUTPUT_DIR"
swiftc -sdk "$SDK_PATH" -target arm64-apple-macosx13.0 -parse-as-library \
  -module-cache-path "$BUILD_DIR/module-cache-arm64" \
  "$SOURCE" -framework SwiftUI -framework AppKit -framework UniformTypeIdentifiers \
  -o "$BUILD_DIR/TurdusMerulaGUI-arm64"
swiftc -sdk "$SDK_PATH" -target x86_64-apple-macosx13.0 -parse-as-library \
  -module-cache-path "$BUILD_DIR/module-cache-x86_64" \
  "$SOURCE" -framework SwiftUI -framework AppKit -framework UniformTypeIdentifiers \
  -o "$BUILD_DIR/TurdusMerulaGUI-x86_64"
lipo -create "$BUILD_DIR/TurdusMerulaGUI-arm64" "$BUILD_DIR/TurdusMerulaGUI-x86_64" \
  -output "$BUILD_DIR/TurdusMerulaGUI"

mkdir -p "$APP_PATH/Contents/MacOS" "$APP_PATH/Contents/Resources"
cp "$BUILD_DIR/TurdusMerulaGUI" "$APP_PATH/Contents/MacOS/TurdusMerulaGUI"
cp "$SCRIPT_DIR/Info.plist" "$APP_PATH/Contents/Info.plist"
cp "$SCRIPT_DIR/assets/AppIcon.icns" "$APP_PATH/Contents/Resources/AppIcon.icns"
cp -R "$SCRIPT_DIR/localizations/." "$APP_PATH/Contents/Resources/"

TOOLS_DIR="${TURDUS_TOOLS_DIR:-}"
if [[ -z "$TOOLS_DIR" && -d "$SCRIPT_DIR/TurdusTools" ]]; then
  TOOLS_DIR="$SCRIPT_DIR/TurdusTools"
fi
if [[ -n "$TOOLS_DIR" ]]; then
  if [[ ! -x "$TOOLS_DIR/bin/turdus_merula" || ! -x "$TOOLS_DIR/bin/turdusra1n" ]]; then
    printf 'TURDUS_TOOLS_DIR must contain executable bin/turdus_merula and bin/turdusra1n.\n' >&2
    exit 2
  fi
  rm -rf "$APP_PATH/Contents/Resources/TurdusTools"
  cp -R "$TOOLS_DIR" "$APP_PATH/Contents/Resources/TurdusTools"
fi

codesign --force --deep --sign - "$APP_PATH"
DMG_PATH="$OUTPUT_DIR/TurdusMerulaGUI-Universal.dmg"
hdiutil create -volname "Turdus Merula GUI" -srcfolder "$APP_PATH" -ov -format UDZO "$DMG_PATH"
printf '\nApp: %s\nDMG: %s\n' "$APP_PATH" "$DMG_PATH"
