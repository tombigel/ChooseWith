# Choose With

**Don't just open with. Choose with.**

[Website and docs](https://tombigel.github.io/ChooseWith/)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/demo-dark.gif">
  <img src="docs/assets/demo-light.gif" width="760" alt="Double-clicking a .3mf file in Finder shows a Choose With menu with three slicers: BambuStudio, Snapmaker Orca and OrcaSlicer. OrcaSlicer is chosen.">
</picture>

The name is a twist on the Finder's **Open With** menu. Normally a file opens with
one fixed app; with Choose With, you choose what it opens with, every time.

Choose With is a small macOS app. Make it the default for the file extensions you
pick, and opening one of those files (double-click, ⌘↓, or `open file.ext`) shows a
menu at your pointer with every app that can open it.

## Using the menu

- **Return** opens the first app (it starts highlighted); **1–9** pick the first nine;
  **Esc** cancels.
- The app you chose last for an extension is listed first, unless you've set your
  own order for it.
- Apps you've hidden are one step away under **More Apps**.
- Select several files to open them together; only apps that can open all of them
  are listed.
- **Other…** picks any app; **Show in Finder** reveals the files.

## Install

**Homebrew**

```bash
brew tap tombigel/tap
brew trust tombigel/tap        # Homebrew asks you to trust third-party taps once
brew install --cask choose-with
```

This installs the app and the `choosewith` command line.

**Download**

Get `ChooseWith-<version>.zip` from the
[latest release](https://github.com/tombigel/ChooseWith/releases/latest), unzip it,
and move **ChooseWith.app** to Applications. It's signed with a Developer ID and
notarized by Apple.

Requires macOS 13 or later; universal (Apple Silicon and Intel).

**Build from source**

```bash
./build.sh
```

Builds `ChooseWith.app` and installs it to `~/Applications`.

## Updating

- Homebrew: `brew upgrade --cask choose-with`
- Download: replace the app with the one from the latest release. Your settings are
  kept.

## Uninstalling

First give your extensions back to the apps that opened them before, from Settings
(the trash next to each) or:

```bash
choosewith --unregister-all
```

Then quit Choose With from its menu bar icon and delete the app, or run
`brew uninstall --cask choose-with` (add `--zap` to remove its settings too). If you
skip the first step, macOS picks another app for those extensions on its own.

## Privacy

Choose With makes no network connections and collects nothing. Its settings are stored
locally in `~/Library/Preferences/com.tombigel.ChooseWith.plist`. With sync on, a
copy is kept in your own iCloud Drive, which macOS syncs. The only links it
opens are the website, GitHub and bug-report links you click.

## Settings

Open **Choose With** (Spotlight or `~/Applications`), press ⌘, while it's running,
or choose **Choose With Settings…** at the bottom of any menu.

**Extensions**
- Add extensions in the field at the bottom of the list (`md, txt, json`).
- The **pencil** next to an extension opens its app list: drag apps to reorder them
  (or right-click for Move to Top / Up / Down / Bottom), and untick the ones you
  don't need so they move under **More Apps**. **Show All**, **Hide All** and
  **Reset** are at the bottom.
- The **trash** removes an extension and gives it back to the app that opened it
  before.
- Apps, folders, disks, aliases and links can't be added, so opening them always
  works as usual.

**Behavior**
- **Start at login** keeps the menu instant after a restart. Choose With runs in
  the background without a Dock icon.
- **Take extensions back if another app claims them.** Apps can make themselves the
  default for a file type. With this off, Choose With warns you: the menu bar icon
  turns orange with a count, and Settings shows a banner with **Take Back**. With
  it on, Choose With switches them back automatically, posts a quiet notification,
  and notes it on the extension's row (it stops if an app re-claims the same
  extension 3 times in an hour).

**Appearance**
- Show or hide the menu bar icon, the splash screen, and Help when opening Choose
  With.

**Sync**
- **Sync through iCloud Drive** keeps your extensions, app lists and settings the
  same on every Mac where it's on. Turn it on in Settings on each Mac; if iCloud
  Drive already has settings, you choose whether to use them or this Mac's.
- A change on any Mac applies to all of them, including mistakes like removing an
  extension. Before Choose With replaces settings, on either side, it saves a backup
  to `~/Library/Application Support/Choose With/Backups` (the last 10). Bring one
  back with **Import…**.
- The file is `iCloud Drive/Choose With/Choose With Settings.json`, the same format
  as Export. It's read and validated like an import, and changes from another Mac
  are applied within about a minute, with a notification.
- If two Macs change settings before syncing, the newer change wins and the other
  is backed up.

**Apps on some Macs only**
- Each extension has one app list for all your Macs. A Mac uses the apps it has, in
  that order, so if the first app isn't installed there, the next one comes first.
- Apps from your other Macs keep their place when you edit the list on a Mac that
  doesn't have them. The app list shows how many there are, and `choosewith --list`
  shows them.

**Export / Import**
- **Export…** saves your extensions, app lists and settings to a JSON file you can
  keep with your dotfiles, put in iCloud Drive, or import on another Mac. The file
  is named with the Mac's name and the date (`Choose With Settings - Tom's MacBook
  Pro - 2026-11-25.json`), and records the same, plus the app version, in its
  `info` entry.
- **Import…** shows where and when the file was exported and exactly what will
  change before applying anything. It replaces
  this Mac's setup with the file's.
- Per-Mac things aren't included (or synced): Start at login, which app each
  extension goes back to, take-back history, and whether sync is on.
- An imported file is treated as untrusted: only regular files up to 1 MB are read,
  and every extension and app ID is validated. Nothing in it is ever run.

## Menu bar icon

Shows your active extensions (the full list in a submenu; click one to customize
it), and has Settings, How it works?, About, GitHub, Report a Bug, Start at Login,
Hide Menu Bar Icon and Quit. When another app has taken an extension, the icon turns
orange and the menu offers **Take Back**. When the icon is hidden, open the app
again to get back to Settings.

## Command line

Everything in Settings is also available from the terminal; a running copy of the
app picks up changes right away. `choosewith --help` lists every option.

Homebrew puts `choosewith` on your PATH. Otherwise it's the app's own binary:
`/Applications/ChooseWith.app/Contents/MacOS/ChooseWith` (or `./choosewith` in this
repo, for a build installed with `build.sh`).

```bash
choosewith --register md txt            # use the menu for these extensions
choosewith --unregister md            # give .md back to its previous app
choosewith --unregister-all           # give every extension back (before uninstalling)
choosewith --status                   # extensions, their state, all settings

choosewith --list svg                 # apps for .svg in menu order (hidden marked)
choosewith --order svg Gapplin,Inkscape   # put these first (names or bundle IDs)
choosewith --hide svg Safari "Google Chrome"   # move under "More Apps"
choosewith --show svg Safari          # show again
choosewith --reset svg                # default order, all shown

choosewith --take-back on             # take extensions back automatically
choosewith --take-back-now            # reclaim anything another app took

choosewith --export settings.json     # save your setup (no file: print it)
choosewith --export ~/Desktop         # a folder: named with the Mac and date
choosewith --import settings.json --dry-run   # show what would change
choosewith --import settings.json     # apply it

choosewith --sync on                  # sync through iCloud Drive
choosewith --sync on --keep icloud    # ...using the settings already there
choosewith --sync status              # file location and last sync
choosewith --sync off

choosewith --login on                 # start at login
choosewith --menubar off              # hide the menu bar icon
choosewith --splash off               # no splash screen
choosewith --help-on-launch off       # no Help window on open
```

## Signing and releases

`build.sh` signs with your **Developer ID Application** certificate if it's in the
keychain (or set `SIGN_ID`), with the hardened runtime. Without one it signs ad hoc,
which only runs on the Mac that built it.

To notarize and package a zip others can download, store notary credentials once:

```bash
xcrun notarytool store-credentials OpenWithPopup --apple-id you@example.com --team-id TEAMID
```

then:

```bash
NOTARIZE=1 ./build.sh
```

which writes `dist/ChooseWith-<version>.zip` and prints its SHA-256. The version
comes from `CFBundleShortVersionString` in `Info.plist`.

## Tests

```bash
./Tests/run.sh
```

Tests app-list merging, settings files and sync. They use their own preferences and
temporary folders, so they never touch your settings or iCloud Drive.

## Stats

A daily workflow (`.github/workflows/stats.yml`) saves download counts, stars and
repo traffic to the [`stats` branch](https://github.com/tombigel/ChooseWith/tree/stats)
([summary](https://github.com/tombigel/ChooseWith/blob/stats/SUMMARY.md)). Each
release also has a `-homebrew.zip` copy that the cask downloads, so Homebrew
installs are counted apart from direct downloads. Traffic needs a `STATS_TOKEN`
secret; the branch's README explains it.

## Demo GIF and preview image

The README's demo is recorded from the website's animation. With the site served
locally (`python3 -m http.server 8765 --directory docs`), run
`node tools/record-demo.mjs` to re-record `docs/assets/demo-light.gif` and
`demo-dark.gif` (needs Google Chrome and ffmpeg).
`node tools/social-preview.mjs` renders `docs/assets/social-preview.png`, the
image for link previews (upload it in the repo's Settings › Social preview).

## Icon

The app icon is an Icon Composer file, `Resources/AppIcon.icon` (open it in Icon
Composer to edit). `build.sh` compiles it with `actool`.

## License

MIT. See [LICENSE](LICENSE).

Found a bug? [Report it](https://github.com/tombigel/ChooseWith/issues/new?template=bug_report.yml). Changes are listed in the [changelog](CHANGELOG.md).
