#!/bin/bash
# Builds Exposure Text Editor.app from source. No Xcode project, no
# dependencies — just the Swift compiler that ships with the developer tools.
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="Exposure Text Editor"
BINARY_NAME="ExposureTextEditor"
BUILD_DIR="build"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
SIZE_LIMIT_KB=2048   # the 2 MB bonus target

echo "==> Cleaning"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

echo "==> Building app icon"
if [ ! -f "$BUILD_DIR/AppIcon.icns" ]; then
  mkdir -p "$BUILD_DIR"
  swiftc -O -o "$BUILD_DIR/makeicon" tools/MakeIcon.swift
  "$BUILD_DIR/makeicon" "$BUILD_DIR/AppIcon.iconset" > /dev/null
  iconutil -c icns "$BUILD_DIR/AppIcon.iconset" -o "$BUILD_DIR/AppIcon.icns"
  rm -rf "$BUILD_DIR/AppIcon.iconset" "$BUILD_DIR/makeicon"
fi
cp "$BUILD_DIR/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"

echo "==> Compiling"
# -O and whole-module optimisation, then strip symbols: this is most of the
# reason the finished app fits in well under 2 MB.
swiftc \
  -O -whole-module-optimization \
  -swift-version 5 \
  -module-name "$BINARY_NAME" \
  -target arm64-apple-macos14.0 \
  -o "$APP_DIR/Contents/MacOS/$BINARY_NAME" \
  src/*.swift

strip -u -r "$APP_DIR/Contents/MacOS/$BINARY_NAME" 2>/dev/null || true

echo "==> Assembling bundle"
cp Resources/Info.plist "$APP_DIR/Contents/Info.plist"
printf 'APPL????' > "$APP_DIR/Contents/PkgInfo"

echo "==> Signing"
# codesign refuses a bundle carrying com.apple.FinderInfo. On an iCloud-synced
# folder (Desktop, Documents) the file provider keeps putting it back, so clear
# and sign in a tight loop rather than assuming one pass is enough.
SIGNED=0
for _ in 1 2 3; do
  xattr -cr "$APP_DIR" 2>/dev/null || true
  if codesign --force --sign - --timestamp=none "$APP_DIR" 2>/dev/null; then
    SIGNED=1
    break
  fi
  sleep 1
done
if [ "$SIGNED" = "1" ]; then
  echo "    ad-hoc signed"
else
  # The Mach-O is still linker-signed, so the app runs; only the bundle
  # signature is missing.
  echo "    NOTE: bundle signing skipped (iCloud xattrs); the app still runs"
fi

SIZE_KB=$(du -sk "$APP_DIR" | cut -f1)
BIN_KB=$(du -sk "$APP_DIR/Contents/MacOS/$BINARY_NAME" | cut -f1)

echo
echo "==> Built $APP_DIR"
echo "    binary      ${BIN_KB} KB"
echo "    app bundle  ${SIZE_KB} KB  (limit ${SIZE_LIMIT_KB} KB)"
if [ "$SIZE_KB" -le "$SIZE_LIMIT_KB" ]; then
  echo "    ✓ under 2 MB"
else
  echo "    ✗ over 2 MB"
  exit 1
fi
echo
echo "Run it with:  open \"$APP_DIR\""
