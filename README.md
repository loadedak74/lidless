<img src="assets/icon.png" width="96" alt="LIDLESS icon">

# LIDLESS

**Lid open. Screen off.** A small menu bar app that turns off your MacBook's built-in display while you work on an external screen. Your keyboard and trackpad keep working.

[![Watch the LIDLESS showcase video](docs/showcase.jpg)](docs/showcase.mp4)

## Features
- Removes the built-in display from your desktop (no black overlay, no dimming)
- One shortcut: **⌃⌥⌘L** turns it off or on
- Automatic mode: off when a screen connects, back on when it disconnects
- Emergency Restore in the menu
- AirPlay screens (experimental)

## Requirements
- A MacBook with macOS 14 or later, and an external screen
- The build is universal (Apple Silicon and Intel), but it has not been tested on Intel yet

## Install
1. Download `LIDLESS.dmg` from [Releases](../../releases).
2. Open it and drag LIDLESS into Applications.
3. Open LIDLESS. macOS will block it the first time, because the app is not notarized by Apple.
4. Go to **System Settings → Privacy & Security** and click **Open Anyway**.

LIDLESS lives in the menu bar. It has no Dock icon.

## If the screen stays off
1. Press ⌃⌥⌘L, or choose Emergency Restore in the menu.
2. Unplug the external screen, then close and reopen the lid.
3. Restart your Mac. The change never survives a restart.

## Good to know
LIDLESS uses an undocumented macOS function (`CGSConfigureDisplayEnabled`). A macOS update could break it.

**Privacy:** the app makes no network connections and collects no data.

**Uninstall:** quit LIDLESS, delete it from Applications and remove it from Login Items.

## Build from source
Requires the Xcode command line tools.

    bash build.sh            # app in build/LIDLESS.app
    bash make-installer.sh   # installer in build/LIDLESS.dmg

LIDLESS is an independent project and is not affiliated with Apple.
