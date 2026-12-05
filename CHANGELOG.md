# Changelog

All notable changes to Choose With. Versions follow [Semantic Versioning](https://semver.org).

## 1.3.1 — 2026-12-05

- The website moved to [choose.tombigel.com](https://choose.tombigel.com/): Help,
  Home Page and the docs links in the app open it there.

## 1.3.0 — 2026-12-03

- Help opens the docs on the website: Help ▸ Choose With Help (⌘?), Help in the menu
  bar icon's menu, and the ? in Settings. The welcome window (how it works, tips) is
  still shown when opening the app, and is in Help ▸ Welcome to Choose With.
- Help ▸ Keyboard Shortcuts (⌘/): the menu's keys and the app's shortcuts.
- Help menu: Home Page, Release Notes and Suggest a Feature… beside GitHub and Report a Bug….

## 1.2.0 — 2026-11-29

- Sync through iCloud Drive: one switch in Settings keeps extensions, app lists and
  settings the same on every Mac where it's on. Turning it on warns that changes
  apply everywhere; settings it replaces are backed up (the last 10) so they can be
  brought back with Import. Also `choosewith --sync on|off|now|status`.
- Apps that aren't installed on a Mac are skipped there, so the next app in the list
  comes first. Editing an app list on that Mac keeps them in place for the others.
- Tests in the repo: `./Tests/run.sh`.

## 1.1.0 — 2026-11-25

- Exported settings files are named with the Mac's name and the date, and record
  where, when and from which version they were exported. Import shows that before
  applying. `--export` to a folder uses the same name.

## 1.0.0 — 2026-11-25

First release.

- Menu at the pointer with app icons when you open a file of a chosen extension;
  Return opens the first app, 1–9 pick others, Esc cancels
- Multi-file selections list only apps that can open all of them; Other… and
  Show in Finder
- Per-extension app lists: reorder (drag, or right-click Move) and hide apps, which
  move under More Apps
- Settings in a System Settings–style form; Help and a splash screen, each optional
- Menu bar icon with your extensions, Settings, Help, About, GitHub and Report a Bug
- Takeover warnings: an orange menu bar icon and a Settings banner when another app
  claims one of your extensions, with optional automatic take-back and notifications
- Start at login; runs in the background without a Dock icon
- Export / Import settings as JSON, validated as untrusted input
- Full command line: `--help` lists every option
- Apps, folders, disks, aliases and links can't be added
- Signed with a Developer ID and notarized; universal; macOS 13 or later
