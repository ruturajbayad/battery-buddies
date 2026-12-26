<p align="center"><img src="docs/icon.png" width="128" alt="Battery Buddies icon"></p>
<h1 align="center">Battery Buddies</h1>
<p align="center">Your Mac's battery, with 56 tiny animated characters living on it.</p>
<p align="center"><img src="docs/panel.png" width="360" alt="The Battery Buddies pop-up, with a grid of characters"></p>

## Install

1. Download it from the [website](https://ruturajbayad.github.io/battery-buddies/) or from [Releases](../../releases/latest).
2. Drag the app to Applications and open it.
3. Look up at your menu bar and pick a character.

Needs macOS 13 or later. Built for Apple and Intel Macs, and notarized by Apple.

The app checks for a new version once a day and updates itself. You can turn that off in **Settings**.

Two battery icons? Open the pop-up, then **Settings → Hide Apple's battery icon**.

## What it does

- **56 characters** in pixel, dithered, dotted, glass and hand-drawn styles. Each one reacts to your charge, to charging and to a low battery.
- **Battery Saver** switches your Mac's Low Power Mode on or off.
- **Lid closed** keeps your Mac working when you shut it. It stops under 15% or if the Mac gets hot.
- **Light on battery.** On battery it draws 30 frames a second, and it stops when you are away. Choose *Lowest* for a still icon.

## Updates

Raise the number in `VERSION`, commit, and run `./release.sh publish`. The app only installs a newer version that is signed by the same developer.

## Permissions

The two switches ask for your Mac password the first time. That adds a rule in `/etc/sudoers.d/batterybuddies` which allows six exact `pmset` commands and nothing else. **Settings → Ask every time** removes it.

## Build it yourself

```sh
./build.sh                                                            # makes "Battery Buddies.app"
"./Battery Buddies.app/Contents/MacOS/BatteryBuddies" --test          # drawing and settings checks
"./Battery Buddies.app/Contents/MacOS/BatteryBuddies" --livetest --windowed   # checks in the real menu bar
./release.sh                                                          # signed and notarized DMG (needs a Developer ID)
./release.sh publish                                                  # the same, then sends it to everyone as an update
```

| Folder | What is in it |
|---|---|
| `designs/index.html` | Every character, and a page to preview them. The app is built from this file. |
| `Sources/` | The Mac app, in Swift. |
| `js/` | Runs the characters inside the app. |
| `installer/` | App icon and DMG window. |
| `docs/` | The website. Run `./site.sh` after changing it or a character. |
| `social/` | Images for posts. |
