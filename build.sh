#!/bin/zsh
# 构建 人生刻度 (LifeScale.app)。只需要 Command Line Tools，不需要 Xcode。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD="$ROOT/build"
APP="$BUILD/LifeScale.app"
TARGET="arm64-apple-macos14.0"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "==> 编译 Swift 源码"
env -u SDKROOT swiftc -O -wmo \
  -target "$TARGET" \
  -framework AppKit -framework SwiftUI -framework Combine \
  -o "$APP/Contents/MacOS/LifeScale" \
  "$ROOT"/Sources/*.swift

cp "$ROOT/Info.plist" "$APP/Contents/Info.plist"

echo "==> 生成应用图标"
if env -u SDKROOT swiftc -O -target "$TARGET" -framework AppKit \
     -o "$BUILD/icongen" "$ROOT/Tools/main.swift" 2>/dev/null \
   && "$BUILD/icongen" "$BUILD/icon_1024.png" 2>/dev/null; then
  ICONSET="$BUILD/icon.iconset"
  rm -rf "$ICONSET"
  mkdir -p "$ICONSET"
  for spec in "16:16x16" "32:16x16@2x" "32:32x32" "64:32x32@2x" "128:128x128" "256:128x128@2x" \
              "256:256x256" "512:256x256@2x" "512:512x512" "1024:512x512@2x"; do
    px="${spec%%:*}"
    name="${spec##*:}"
    sips -z "$px" "$px" "$BUILD/icon_1024.png" --out "$ICONSET/icon_${name}.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$BUILD/AppIcon.icns"
  cp "$BUILD/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
  rm -rf "$ICONSET"
else
  echo "    (图标生成跳过，不影响使用)"
fi

echo "==> 签名（ad-hoc）"
codesign --force --sign - "$APP"

echo "==> 完成：$APP"
du -sh "$APP" | awk '{print "    体积: " $1}'
