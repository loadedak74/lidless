#!/bin/bash
# Builds LIDLESS and packs it into a drag-to-Applications disk image.
set -euo pipefail
cd "$(dirname "$0")"
bash build.sh
[ -d /Volumes/LIDLESS ] && hdiutil detach /Volumes/LIDLESS -quiet
STAGE="$(mktemp -d)"
cp -R build/LIDLESS.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"
mkdir "$STAGE/.background"
cp assets/background.png "$STAGE/.background/background.png"
hdiutil create -volname LIDLESS -srcfolder "$STAGE" -fs HFS+ -ov -format UDRW build/rw.dmg -quiet
hdiutil attach build/rw.dmg -noautoopen -quiet
# macOS will ask to let Terminal control Finder: that is this window layout step.
osascript <<'AS'
tell application "Finder"
  tell disk "LIDLESS"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set bounds of container window to {200, 120, 860, 548}
    set opts to icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 112
    set text size of opts to 13
    set background picture of opts to file ".background:background.png"
    set position of item "LIDLESS.app" of container window to {165, 215}
    set position of item "Applications" of container window to {495, 215}
    close
    open
    delay 2
    close
  end tell
end tell
AS
sync
hdiutil detach /Volumes/LIDLESS -quiet
hdiutil convert build/rw.dmg -format UDZO -ov -o build/LIDLESS.dmg -quiet
rm -rf build/rw.dmg "$STAGE"
open build/LIDLESS.dmg
echo "Installer: build/LIDLESS.dmg"
