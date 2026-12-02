# Using Choose With

Choose With becomes the default app for the file extensions you pick. Opening one of
those files (double-click, ⌘↓, or `open file.ext`) shows a menu at your pointer with
every app that can open it.

Back to the [README](README.md) · [Command line](CLI.md)

## The menu

- **Return** opens the first app (it starts highlighted); **1–9** pick the first nine;
  **Esc** cancels.
- The app you chose last for an extension is listed first, unless you've set your
  own order for it.
- Apps you've hidden are one step away under **More Apps**.
- Select several files to open them together; only apps that can open all of them
  are listed.
- **Other…** picks any app; **Show in Finder** reveals the files.
- **Choose With Settings…** at the bottom opens Settings.

## Settings

Open **Choose With** (Spotlight or `~/Applications`), press ⌘, while it's running,
or choose **Choose With Settings…** at the bottom of any menu.

### Extensions

- Add extensions in the field at the bottom of the list (`md, txt, json`). Separate
  several with commas or spaces.
- The **trash** removes an extension and gives it back to the app that opened it
  before.
- Each row shows the app count and, if another app has taken the extension, an
  orange **Opens in …** label with a **Take Back** button.
- Apps, folders, disks, aliases and links can't be added, so opening them always
  works as usual.

### App lists

The **pencil** next to an extension opens its app list.

- Drag apps to reorder them, or right-click one for Move to Top / Up / Down / Bottom.
- Untick the ones you don't need so they move under **More Apps**.
- **Show All**, **Hide All** and **Reset** are at the bottom. Reset returns to the
  default order with every app shown.
- The list stays in sync with installed apps. New apps are added at the end, shown.

### Behavior

- **Start at login** keeps the menu instant after a restart. Choose With runs in
  the background without a Dock icon.
- **Take extensions back if another app claims them.** See [Takeovers](#takeovers).

### Appearance

- Show or hide the menu bar icon, the splash screen, and the welcome window when
  opening Choose With.

## Takeovers

Apps can make themselves the default for a file type, often when they're installed
or updated. Choose With watches for this.

- With **Take extensions back** off (the default), Choose With warns you: the menu
  bar icon turns orange with a count, and Settings shows a banner with **Take Back**.
- With it on, Choose With switches them back automatically, posts a quiet
  notification, and notes it on the extension's row.
- If an app re-claims the same extension 3 times in an hour, Choose With stops and
  leaves it to you, so the two apps don't fight.

## Sync across Macs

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

### Apps on some Macs only

- Each extension has one app list for all your Macs. A Mac uses the apps it has, in
  that order, so if the first app isn't installed there, the next one comes first.
- Apps from your other Macs keep their place when you edit the list on a Mac that
  doesn't have them. The app list shows how many there are, and `choosewith --list`
  shows them.

## Export and import

- **Export…** saves your extensions, app lists and settings to a JSON file you can
  keep with your dotfiles, put in iCloud Drive, or import on another Mac. The file
  is named with the Mac's name and the date (`Choose With Settings - Tom's MacBook
  Pro - 2026-11-25.json`), and records the same, plus the app version, in its
  `info` entry.
- **Import…** shows where and when the file was exported and exactly what will
  change before applying anything. It replaces this Mac's setup with the file's.
- Per-Mac things aren't included (or synced): Start at login, which app each
  extension goes back to, take-back history, and whether sync is on.
- An imported file is treated as untrusted: only regular files up to 1 MB are read,
  and every extension and app ID is validated. Nothing in it is ever run.

## Menu bar icon

Shows your active extensions (the full list in a submenu; click one to customize
it), and has Settings, Help (the docs), About, GitHub, Report a Bug, Start at Login,
Hide Menu Bar Icon and Quit. When another app has taken an extension, the icon turns
orange and the menu offers **Take Back**. When the icon is hidden, open the app
again to get back to Settings.
