# Development

Choose With is plain Swift (AppKit and SwiftUI), built with `swiftc` from a shell
script. No Xcode project is needed.

Back to the [README](README.md)

## Building

```bash
./build.sh
```

Builds a universal `ChooseWith.app` (Apple Silicon and Intel) and installs it to
`~/Applications`. `./choosewith` in this repo runs that installed copy's command line.

## Signing

`build.sh` signs with your **Developer ID Application** certificate if it's in the
keychain (or set `SIGN_ID`), with the hardened runtime. Without one it signs ad hoc,
which only runs on the Mac that built it.

## Notarizing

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

## Releasing

```bash
./release.sh 1.2.0 --dry-run   # everything up to a verified zip; publishes nothing
./release.sh 1.2.0             # build, notarize, verify, tag, release, update the tap
```

Before running it, add a `## 1.2.0 — date` section to [CHANGELOG.md](CHANGELOG.md)
and commit your work. It needs the notarytool keychain profile above and `gh` signed
in. Each release has two copies of the zip: `ChooseWith-<version>.zip` for direct
downloads and `ChooseWith-<version>-homebrew.zip`, which the cask in
[tombigel/homebrew-tap](https://github.com/tombigel/homebrew-tap) downloads, so the
two are counted apart.

## Tests

```bash
./Tests/run.sh
```

Tests app-list merging, settings files and sync. They use their own preferences and
temporary folders, so they never touch your settings or iCloud Drive.

## Stats

A daily workflow (`.github/workflows/stats.yml`) saves download counts, stars and
repo traffic to the [`stats` branch](https://github.com/tombigel/ChooseWith/tree/stats)
([summary](https://github.com/tombigel/ChooseWith/blob/stats/SUMMARY.md)), using
`tools/collect-stats.py`. Homebrew installs are counted apart from direct downloads
thanks to the `-homebrew.zip` copy. Traffic needs a `STATS_TOKEN` secret; the
branch's README explains it.

## Website

The site in `docs/` is plain HTML, CSS and JS, served by GitHub Pages from `main`.
To preview it locally:

```bash
python3 -m http.server 8765 --directory docs
```

## Demo GIF and preview image

The README's demo is recorded from the website's animation. With the site served
locally as above, run `node tools/record-demo.mjs` to re-record
`docs/assets/demo-light.gif` and `demo-dark.gif` (needs Google Chrome and ffmpeg).
`node tools/social-preview.mjs` renders `docs/assets/social-preview.png`, the
image for link previews (upload it in the repo's Settings › Social preview).

## Icon

The app icon is an Icon Composer file, `Resources/AppIcon.icon` (open it in Icon
Composer to edit). `build.sh` compiles it with `actool`.
