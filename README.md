# LIDLESS

Lid open. Screen off. A menu bar app that turns off a MacBook's built-in display while an external monitor is connected.

Early version. It uses an undocumented macOS function, so a macOS update could break it.

## Build
Requires macOS 14 or later and the Xcode command line tools.

    bash build.sh            # app in build/LIDLESS.app
    bash make-installer.sh   # installer in build/LIDLESS.dmg

## Use
Control-Option-Command-L turns the built-in display off or on.

## If the screen stays off
1. Press Control-Option-Command-L, or choose Emergency Restore in the menu.
2. Run `./build/lidless-restore` in Terminal.
3. Unplug the monitor, then close and reopen the lid.
4. Restart the Mac.
