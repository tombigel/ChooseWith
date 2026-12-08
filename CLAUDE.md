# Choose With: notes for Claude Code

A small Mac app (Swift, AppKit and SwiftUI, built with `swiftc` from `build.sh`, no
Xcode project) plus its website in `docs/` (plain HTML, CSS and JS on GitHub Pages).
See README.md, USAGE.md, CLI.md and DEVELOPMENT.md.

## Rules

- **Acknowledgements:** every open-source or licensed code, font, icon or graphic that
  requires attribution is credited, with its license and copyright notice, in
  README.md (Acknowledgements) and on the docs site (`docs/docs.html#acknowledgements`).
  If a license requires its notice to ship with the app, add the full text to a notices
  file copied into the app bundle by `build.sh`. Update all of them in the same change
  whenever a dependency or asset is added, changed or removed. Today nothing
  third-party is bundled; keep it that way unless there's a good reason.
- **Accessibility:** the app and the site aim for WCAG 2.1 AA. Keep text contrast at
  4.5:1 (3:1 for icons and large text), don't use color alone to carry meaning, give
  icon-only controls an accessibility label, keep everything usable from the keyboard,
  and respect Reduce Motion. Update the docs' Accessibility section when this changes;
  it names WCAG 2.1 AA only.
- **Privacy:** the app makes no network connections and collects nothing. Any change
  to that needs the Privacy sections in README.md and `docs/docs.html` updated first.
- Text is US English. The app's build and tests need macOS (`./build.sh`,
  `./Tests/run.sh`).
