# Choose With

**Don't just open with. Choose with.**

[Website and docs](https://choose.tombigel.com/)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/demo-dark.gif">
  <img src="docs/assets/demo-light.gif" width="760" alt="Double-clicking a .3mf file in Finder shows a Choose With menu with three slicers: BambuStudio, Snapmaker Orca and OrcaSlicer. OrcaSlicer is chosen.">
</picture>

Choose With is a small Mac app, basically a more advanced version of the Mac's
**Open With** menu. Make it the default for the file extensions you pick, and
opening one of those files (double-click, ⌘↓, or `open file.ext`) shows a menu at
your pointer with every app that can open it.

## Features

- **Your apps, your order.** Set the order of apps for each extension, and hide the
  ones you rarely use under **More Apps**.
- **Fast from the keyboard.** Return opens the first app, 1–9 pick the others, Esc
  cancels. The app you chose last comes first next time.
- **Takes it back.** When an app update grabs one of your extensions, Choose With
  warns you, or takes it back automatically.
- **Sync across Macs** through iCloud Drive, if you want it, with backups.
- **Export and import** your setup as a JSON file.
- **Command line** for everything in Settings.
- Free, open source, and makes no network connections.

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

To build it yourself, see [DEVELOPMENT.md](DEVELOPMENT.md).

## Getting started

1. Open **Choose With** from Applications or Spotlight. Settings opens.
2. Type the extensions you want a choice for in the field at the bottom of the list,
   for example `3mf, svg, md`, and press Return.
3. Turn on **Start at login** so the menu is instant after a restart.
4. Open one of those files in Finder. The menu appears at your pointer.

**Return** opens the first app, **1–9** pick the first nine, **Esc** cancels.

## More

- [Usage](USAGE.md): the menu, Settings, takeovers, sync across Macs, export and
  import, the menu bar icon.
- [Command line](CLI.md): everything in Settings, from the terminal.
- [Development](DEVELOPMENT.md): building, signing, releases, tests and stats.
- [Changelog](CHANGELOG.md)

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

## Acknowledgements

Choose With bundles no third-party code, fonts or images. It uses only Apple's system
frameworks (AppKit, SwiftUI, Foundation and others), which ship with macOS, and SF
Symbols for its menu bar and settings icons, under Apple's terms for SF Symbols.
The app icon, the website's styles, scripts and demo are the project's own; the site
uses system fonts and loads nothing from other sites.

The Swift runtime comes with macOS and isn't bundled either, so there are no
third-party license notices to ship with the app. Build-time tools (Swift, Xcode's
`actool`, and for the demo GIFs and preview image, Google Chrome and ffmpeg) are not
shipped. Add any new dependency or asset here and
on the website's [Acknowledgements](https://choose.tombigel.com/docs.html#acknowledgements)
when it comes in.

## License

MIT. See [LICENSE](LICENSE); a copy ships inside the app (`Contents/Resources/LICENSE`). Security: see [SECURITY.md](SECURITY.md).

Found a bug? [Report it](https://github.com/tombigel/ChooseWith/issues/new?template=bug_report.yml).
