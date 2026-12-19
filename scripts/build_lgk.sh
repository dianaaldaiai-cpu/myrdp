#!/bin/bash
# يبني LiquidGlassKit كـ framework لـ iOS ويحطه داخل layout/ ليدخل بالـ .deb
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/LiquidGlassKit/Sources/LiquidGlassKit"
FW="$ROOT/layout/Library/Application Support/InstaGlassBar/LiquidGlassKit.framework"
B="$ROOT/.lgkbuild"
MIN=15.0   # الحد الأدنى: Swift Concurrency موجود بالنظام من iOS 15

rm -rf "$FW" "$B"; mkdir -p "$FW" "$B"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"

echo "==> Metal shaders"
for f in "$SRC"/*.metal; do
  xcrun -sdk iphoneos metal -c -mios-version-min=$MIN "$f" -o "$B/$(basename "$f").air"
done
xcrun -sdk iphoneos metallib "$B"/*.air -o "$B/default.metallib"

echo "==> Swift"
xcrun -sdk iphoneos swiftc -sdk "$SDK" -target arm64-apple-ios$MIN \
  -module-name LiquidGlassKit -parse-as-library -emit-library -O \
  -Xlinker -install_name -Xlinker @rpath/LiquidGlassKit.framework/LiquidGlassKit \
  "$SRC"/*.swift "$ROOT/Bridge/IGBGlass.swift" \
  -o "$FW/LiquidGlassKit"

echo "==> Bundle layout"
mkdir -p "$FW/LiquidGlassKitShaderResources.bundle"
cp "$ROOT/LiquidGlassKit/Info.plist" "$FW/LiquidGlassKitShaderResources.bundle/Info.plist"
cp "$B/default.metallib" "$FW/LiquidGlassKitShaderResources.bundle/"
cat > "$FW/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>LiquidGlassKit</string>
<key>CFBundleIdentifier</key><string>com.yourname.LiquidGlassKit</string>
<key>CFBundleName</key><string>LiquidGlassKit</string>
<key>CFBundlePackageType</key><string>FMWK</string>
<key>CFBundleVersion</key><string>1.0.1</string>
<key>CFBundleShortVersionString</key><string>1.0.1</string>
<key>MinimumOSVersion</key><string>$MIN</string>
</dict></plist>
PL
command -v ldid >/dev/null && ldid -S "$FW/LiquidGlassKit" || echo "ldid not found, skipping fake-sign"
echo "==> Done: $FW"
