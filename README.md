<p align="center"><img src="docs/icon.png" width="128" alt="Battery Buddies icon"></p>
<h1 align="center">Battery Buddies</h1>
<p align="center">Your Mac's battery, with 56 tiny animated characters living on it.</p>
<p align="center"><img src="docs/panel.png" width="360" alt="The Battery Buddies pop-up, with a grid of characters"></p>

## Install

1. Download it from the [website](https://batterybuddies.app/) or from [Releases](../../releases/latest).
2. Drag the app to Applications and open it.
3. Look up at your menu bar and pick a character.

Needs macOS 13 or later. Built for Apple and Intel Macs, and notarized by Apple.

The app checks for a new version once a day and updates itself. You can turn that off in **Settings**.

Two battery icons? Open the pop-up, then **Settings → Hide Apple's battery icon**.

## What it does

- **56 characters** in pixel, dithered, dotted, glass and hand-drawn styles. Each one reacts to your charge, to charging and to a low battery.
- **A notch with eyes** (MacBooks with a notch). Hover it to see how long you'll last and which app uses the most. Pull its tail to set a timer, or drop files on it to keep them at hand. **Settings → Eyes and tail on the notch** turns it off.
- **Music in the notch.** While Spotify or Apple Music plays, the eyes wear headphones in the colours of the song's cover. Open the notch to see the song and pause, skip or go back.
- **Trackpad edges.** Slide one finger along the right edge for volume and the left edge for brightness. Switch it on in **Settings**.
- **Clean your keyboard.** The keys are ignored for up to a minute while you wipe them.
- **Time left** comes from what your battery really lost over about the last hour, so it doesn't jump with every busy minute. It's an estimate: a video call, a game or a brighter screen makes it drop. Click the ⓘ next to the time to see how it was measured.
- **Battery Saver** switches your Mac's Low Power Mode on or off.
- **Lid closed** keeps your Mac working when you shut it. It stops under 15% or if the Mac gets hot.
- **Light on battery.** On battery it draws 30 frames a second, and it stops when you are away. Choose *Lowest* for a still icon.

## Updates

Updates come through [Sparkle](https://sparkle-project.org) 2.10.0. The app reads `appcast.xml` in this repository about once a day, and **Settings > Check for Updates…** looks straight away. An update is only installed when it was signed with our private key and our Developer ID.

## Permissions

The two switches ask for your Mac password the first time. That adds a rule in `/etc/sudoers.d/batterybuddies` which allows six exact `pmset` commands and nothing else. **Settings → Ask every time** removes it.

**Cleaning the keyboard** needs Accessibility, which macOS 27 calls *System & App Protection Override*. It is used only while you clean, to ignore the keys. What you type is never saved or sent.

**The music buttons** need your OK once for Spotify and once for Apple Music (Automation). Showing the song needs no permission.

## Privacy

No tracking and no account. By itself the app goes online for two things: to look for updates, and to fetch the cover of the Spotify song that is playing from Spotify, without cookies or a login. Apple Music covers come from the Music app on your Mac.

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
