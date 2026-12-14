# Switchboard

Change the default app for whole categories of file types at once on macOS.

**Website:** [switchboard.lwn.lol](https://switchboard.lwn.lol) · **Download:** [latest release](https://github.com/alexlwn123/switchboard/releases/latest)

![Switchboard showing the Word Processing category](docs/screenshot.png)

When you switch text editors, dozens of extensions need pointing at the new one: `.py`, `.rs`, `.toml`, `.yaml` and so on. In Finder that means one Get Info window per extension. Switchboard sorts about 390 extensions into categories such as source code, config, Markdown, spreadsheets, audio, video, images, web pages and archives. Tick a category, pick an app and apply.

## Features

- **15 categories.** Select a whole category at once, or pick single extensions.
- **Current defaults.** See what opens each extension now, and search by extension, kind or app name.
- **App suggestions** for whatever you've selected.
- **A review step** that lists side effects before anything changes. For example, macOS also uses `.ts` for MPEG video files.
- **Backups and undo.** Your settings are backed up before every change. You can undo the last change or restore any earlier backup.
- **A check afterwards** that tells you if anything didn't switch.
- **Apps, installers and disk images are left alone** (`.app`, `.pkg`, `.dmg`, `.command` and so on), so double-clicking them still works.

## Install

You need macOS 14 or later. The app runs on both Apple silicon and Intel Macs.

### Download

1. Download `Switchboard-<version>.zip` from the [latest release](https://github.com/alexlwn123/switchboard/releases/latest).
2. Unzip it and drag `Switchboard.app` to `/Applications`.
3. Open it. The app is ad-hoc signed and not notarized, so macOS blocks it the first time. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.

Instead of step 3, you can run this in Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/Switchboard.app
```

### Build from source

You also need Swift 6 (Xcode 16 or later).

```sh
git clone https://github.com/alexlwn123/switchboard.git
cd switchboard
scripts/build-app.sh
open build/Switchboard.app
```

To keep the app, drag `build/Switchboard.app` to `/Applications`.

## How it works

Since macOS 26.4, Apple's supported API (`NSWorkspace.setDefaultApplication`) asks you to confirm every file type separately, so one editor switch can mean 100+ dialogs. Switchboard instead edits the `LSHandlers` list in `~/Library/Preferences/com.apple.LaunchServices/com.apple.launchservices.secure.plist` directly. It then restarts your user's `lsd` so the change is picked up. [doMyDuti](https://github.com/tsdevau/doMyDuti) uses the same approach.

Backups are saved to `~/Library/Application Support/Switchboard/Backups`.

> [!WARNING]
> Apple doesn't document this file, so a future macOS update could break Switchboard. Some changes only take effect after you log out and back in. Start with a small category and check that files open where you expect.

## Development

```sh
swift test
```

- `SwitchboardCore` holds the extension catalog, the change planning and the settings logic. Its tests use temporary files and never touch your real settings.
- `Switchboard` is the SwiftUI app.

To add or remove extensions, edit the lists in `Sources/SwitchboardCore/Catalog/`.

To package a release, run `scripts/package-release.sh`. It builds a universal app (Apple silicon and Intel) and zips it as `build/Switchboard-<version>.zip`, taking the version from `Support/Info.plist`.

## License

[MIT](LICENSE)
