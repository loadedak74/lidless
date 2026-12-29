#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
# Build once per chip type (Apple Silicon and Intel), then merge them.
ARCHS="arm64 x86_64"
for a in $ARCHS; do swift build -c release --triple $a-apple-macosx14.0; done
APP=build/LIDLESS.app/Contents
rm -rf build; mkdir -p "$APP/MacOS"
merge() { # merge <product> <destination>
  local parts=()
  for a in $ARCHS; do
    parts+=("$(swift build -c release --triple $a-apple-macosx14.0 --show-bin-path)/$1")
  done
  lipo -create "${parts[@]}" -output "$2"
}
merge LIDLESS "$APP/MacOS/LIDLESS"
merge Restore "$APP/MacOS/lidless-restore"
cp "$APP/MacOS/lidless-restore" build/lidless-restore
mkdir -p "$APP/Resources" build/AppIcon.iconset
for n in 16 32 128 256 512; do
  sips -z $n $n assets/icon.png --out build/AppIcon.iconset/icon_${n}x${n}.png >/dev/null
  sips -z $((n*2)) $((n*2)) assets/icon.png --out build/AppIcon.iconset/icon_${n}x${n}@2x.png >/dev/null
done
iconutil -c icns build/AppIcon.iconset -o "$APP/Resources/AppIcon.icns"
cat > "$APP/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>LIDLESS</string>
<key>CFBundleIdentifier</key><string>local.lidless</string>
<key>CFBundleName</key><string>LIDLESS</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1</string>
<key>LSUIElement</key><true/>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
P
codesign --force --deep -s - build/LIDLESS.app
echo "Built build/LIDLESS.app for: $(lipo -archs "$APP/MacOS/LIDLESS")"
