<p align="center"><img src="icons/app.png" width="128" alt="GameMode app icon"></p>

<h1 align="center">GameMode</h1>

<p align="center">Turn macOS Game Mode on or off with one click in the menu bar.</p>

<p align="center"><img src="icons/states.png" width="160" alt="Menu-bar icon: white outline when off, solid green when on"></p>

macOS normally turns on [Game Mode](https://support.apple.com/en-us/105118) by itself, and only while
a game it recognises is in full screen. This small app lets you decide instead, for example when you
play in a window or your game isn't recognised.

## Requirements

- A Mac with Apple silicon (M1 or later)
- macOS 15 or later (tested on 15.8 with Xcode 16.4)
- The full Xcode, installed as `/Applications/Xcode.app`, in the version that matches your macOS

Xcode is needed because it contains `gamepolicyctl`, the Apple tool that switches Game Mode. The
smaller Command Line Tools package doesn't include it. The tool is tied to the macOS version, so the
newest Xcode isn't always the right one:

| Your macOS | Xcode to use | Status |
|---|---|---|
| 15 (Sequoia) | 16.4 | Tested, works. The tool from Xcode 26 crashes here. |
| 26 (Tahoe) | 26 | Should work, not tested yet |
| 27 | 27 | Should work, not tested yet |

You can get older versions from [Apple's downloads page](https://developer.apple.com/download/all/?q=Xcode)
with a free Apple account. If you try a version that isn't listed as tested, please open an issue and
say how it went.

## Install

1. Download **[GameMode.zip](../../releases/latest/download/GameMode.zip)** and unzip it.
2. Move `GameMode.app` to your Applications folder.
3. Open it. macOS blocks it the first time, because the app isn't notarized by Apple.
4. Go to **System Settings → Privacy & Security**, scroll down to **Security**, and click
   **Open Anyway**. The button is available for about an hour after step 3, and you only need to do
   this once per version. Apple explains it [here](https://support.apple.com/guide/mac-help/mh40616/mac).

If you'd rather not run a downloaded app that isn't notarized, you can
[build it yourself](#build-from-source).

To start it at login, add it in **System Settings → General → Login Items**.

## Use

| Action | Result |
|---|---|
| Left-click the icon | Turns Game Mode on or off |
| Right-click the icon | Opens a menu with the status, **Automatic** and **Quit** |

- **Off means forced off.** Games won't turn Game Mode on by themselves until you choose
  **Automatic**, which hands control back to macOS.
- **Quitting** also goes back to Automatic.
- If Game Mode changes some other way, the icon catches up within about 3 seconds.

## Troubleshooting

**There is a `!` next to the icon.** Right-click it to see the error.

- `gamepolicyctl not found`: Xcode is missing, or isn't at `/Applications/Xcode.app`. The app also
  looks for the tool at `~/.local/bin/gamepolicyctl`.
- `gamepolicyctl failed`: your Xcode probably doesn't match your macOS version. See
  [Requirements](#requirements) for which one to use.

**I can't see the icon.** On a MacBook with a notch, a full menu bar can hide icons. Quit another
menu-bar app to make room.

## Build from source

You need [Go](https://go.dev/dl/) (the version in `go.mod`) and Xcode.

```sh
./build.sh           # builds ./GameMode.app
./build.sh install   # also copies it to /Applications
go test ./...
```

The app is one Go file, `main.go`, built on [fyne.io/systray](https://github.com/fyne-io/systray).
The icons are drawn by `icons/gen.swift`.

## Release a new version

Push a version tag. GitHub Actions then tests and builds the app, and publishes a release with
`GameMode.zip` and its SHA-256 checksum.

```sh
git tag v1.0.0
git push origin v1.0.0
```

---

Not affiliated with Apple.
