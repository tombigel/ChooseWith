# Command line

Everything in Settings is also available from the terminal; a running copy of the
app picks up changes right away. `choosewith --help` lists every option.

Back to the [README](README.md) · [Usage](USAGE.md)

## Where it is

Homebrew puts `choosewith` on your PATH. Otherwise it's the app's own binary:

```bash
/Applications/ChooseWith.app/Contents/MacOS/ChooseWith --help
```

In this repo, `./choosewith` runs the copy `build.sh` installed to `~/Applications`.

Apps can be given by bundle ID or by name, in any letter case.

## Extensions

| Option | What it does |
|---|---|
| `--register ext …` | Use the Choose With menu for these extensions. |
| `--unregister ext …` | Give them back to the app that opened them before. |
| `--unregister-all` | Do that for every extension, for example before uninstalling. |
| `--restore ext=bundle.id …` | Hand an extension to a specific app. |
| `--status` | Extensions, their state, and all settings. |

```bash
choosewith --register md txt            # use the menu for these extensions
choosewith --unregister md              # give .md back to its previous app
choosewith --unregister-all             # give every extension back (before uninstalling)
choosewith --status                     # extensions, their state, all settings
```

## Apps in the menu

| Option | What it does |
|---|---|
| `--list ext` | Apps for the extension, in menu order, hidden ones marked. Apps kept for your other Macs are listed too. |
| `--order ext app[,app …]` | Put these apps first, in this order. |
| `--hide ext app …` | Move apps under More Apps. |
| `--show ext app …` | Show hidden apps again. |
| `--reset ext` | Default order, all apps shown. |

```bash
choosewith --list svg                          # apps for .svg in menu order
choosewith --order svg Gapplin,Inkscape        # put these first (names or bundle IDs)
choosewith --hide svg Safari "Google Chrome"   # move under "More Apps"
choosewith --show svg Safari                   # show again
choosewith --reset svg                         # default order, all shown
```

## Takeovers

| Option | What it does |
|---|---|
| `--take-back on\|off` | Take extensions back automatically. |
| `--take-back-now` | Take back every extension another app claimed. |

## Export and import

| Option | What it does |
|---|---|
| `--export [file\|folder]` | Write settings as JSON. No argument prints it; a folder gets a file named with the Mac and date. |
| `--import file` | Replace this Mac's setup with the file's. Prints where and when it was exported. |
| `--import file --dry-run` | Only show what would change. |

```bash
choosewith --export settings.json               # save your setup (no file: print it)
choosewith --export ~/Desktop                   # a folder: named with the Mac and date
choosewith --import settings.json --dry-run     # show what would change
choosewith --import settings.json               # apply it
```

## Sync through iCloud Drive

| Option | What it does |
|---|---|
| `--sync on` | Sync through iCloud Drive. If iCloud Drive already has different settings, it shows what would change and asks you to add `--keep`. |
| `--sync on --keep icloud\|this-mac` | Use the settings in iCloud Drive, or replace them with this Mac's. |
| `--sync now` | Sync right away. |
| `--sync status` | The file's location and the last sync. |
| `--sync off` | Stop syncing this Mac. The file stays in iCloud Drive. |

```bash
choosewith --sync on                  # sync through iCloud Drive
choosewith --sync on --keep icloud    # ...using the settings already there
choosewith --sync status              # file location and last sync
choosewith --sync off
```

When sync is on and the app isn't running, a command that changes settings syncs
them itself.

## Settings

| Option | What it does |
|---|---|
| `--login on\|off` | Start at login. |
| `--menubar on\|off` | Menu bar icon. |
| `--splash on\|off` | Splash screen when opening Choose With. |
| `--help-on-launch on\|off` | The welcome window when opening Choose With. |
| `--help` | List every option. |
