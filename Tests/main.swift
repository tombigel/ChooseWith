// Tests for app-list merging, settings files and iCloud sync. Run with ./Tests/run.sh.
//
// Runs as a plain binary with its own preferences domain and temporary folders
// standing in for iCloud Drive and the backups folder, so it never touches the
// app's real settings, iCloud Drive or default apps.

import Foundation

var failures = 0
func expect(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if !ok { failures += 1 }
    print(ok ? "PASS" : "FAIL", name, ok ? "" : detail())
}

// Isolated preferences and folders.
let domain = ProcessInfo.processInfo.processName
UserDefaults.standard.removePersistentDomain(forName: domain)
let root = FileManager.default.temporaryDirectory.appendingPathComponent("choosewith-tests-\(UUID().uuidString)")
Sync.folderOverride = root.appendingPathComponent("iCloud/Choose With")
Sync.backupsOverride = root.appendingPathComponent("Backups")
defer {
    try? FileManager.default.removeItem(at: root)
    UserDefaults.standard.removePersistentDomain(forName: domain)
}
let fm = FileManager.default

// MARK: - App list merging

let A = "com.a", B = "com.b", C = "com.c", X = "com.x.missing", Y = "com.y.missing"
expect("merge: missing app at the top stays at the top",
       AppLists.merge(saved: [X, A, B], edited: [B, A], installed: [A, B]) == [X, B, A])
expect("merge: missing app follows the app it followed",
       AppLists.merge(saved: [A, X, B], edited: [B, A], installed: [A, B]) == [B, A, X])
expect("merge: several missing apps keep their order",
       AppLists.merge(saved: [A, X, Y, B], edited: [B, A], installed: [A, B]) == [B, A, X, Y])
expect("merge: nothing missing is just the edit",
       AppLists.merge(saved: [A, B, C], edited: [C, B, A], installed: [A, B, C]) == [C, B, A])
expect("merge: no saved list is just the edit",
       AppLists.merge(saved: [], edited: [B, A], installed: [A, B]) == [B, A])
expect("merge: a new app in the edit is kept",
       AppLists.merge(saved: [X, A], edited: [A, C], installed: [A, C]) == [X, A, C])
expect("merge: no duplicates",
       AppLists.merge(saved: [A, X, A], edited: [A], installed: [A]) == [A, X])

// MARK: - Settings files

let exported = try! ConfigIO.load(ConfigIO.exportData())
expect("export carries info", exported.info?.exportedAt != nil && exported.info?.computer != nil)
expect("import ignores bad info", (try? ConfigIO.load(Data(#"{"version":1,"extensions":[],"info":{"computer":"a\u001bb"}}"#.utf8)))?.info?.computer == nil)
expect("newer format is refused", (try? ConfigIO.load(Data(#"{"version":99,"extensions":[]}"#.utf8))) == nil)
expect("bad extension is refused", (try? ConfigIO.load(Data(#"{"version":1,"extensions":["../x"]}"#.utf8))) == nil)

// MARK: - Sync

func modDate() -> Date? { try? Sync.file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate }
func fileConfig() -> ChooseWithConfig? { (try? Data(contentsOf: Sync.file)).flatMap { try? ConfigIO.load($0) } }
func backups() -> [URL] { (try? fm.contentsOfDirectory(at: Sync.backupsFolder, includingPropertiesForKeys: nil)) ?? [] }
/// Another Mac writing the file.
func writeRemote(splash: Bool, takeBack: Bool, from: String = "Other Mac", at: Date = Date()) {
    let json = """
    {"version":1,"extensions":[],"splash":\(splash),"takeBack":\(takeBack),"menuBarIcon":true,"helpOnLaunch":true,
     "info":{"computer":"\(from)","exportedAt":"\(ISO8601DateFormatter().string(from: at))"}}
    """
    try! Data(json.utf8).write(to: Sync.file, options: .atomic)
}
func tick() { Thread.sleep(forTimeInterval: 1.1) }   // file dates have 1 s steps on some volumes

Prefs.showSplash = true
Prefs.takeBackExtensions = false

// Turning on with nothing in iCloud Drive writes this Mac's settings.
if case .none = Sync.remoteState() { expect("starts with no file", true) } else { expect("starts with no file", false) }
expect("enable: no error", Sync.enable(keep: .thisMac) == nil, Sync.lastError ?? "")
expect("enable: on", Sync.isEnabled)
expect("enable: file written", fileConfig()?.splash == true)
if case .same = Sync.remoteState() { expect("file matches this Mac", true) } else { expect("file matches this Mac", false) }

// Nothing changed: no write.
let before = modDate()
tick(); Sync.check()
expect("no change: file untouched", modDate() == before)

// A change here is written.
Prefs.showSplash = false
Sync.check()
expect("local change: written", fileConfig()?.splash == false)

// A change from another Mac is applied here, and this Mac's version is backed up.
tick()
writeRemote(splash: true, takeBack: true)
let backupsBefore = backups().count
Sync.check()
expect("remote change: applied", Prefs.showSplash == true && Prefs.takeBackExtensions == true)
expect("remote change: backed up", backups().count == backupsBefore + 1)
expect("remote change: status names the Mac", Sync.statusText.contains("Other Mac"), Sync.statusText)

// Applying doesn't echo back a write.
let afterApply = modDate()
tick(); Sync.check()
expect("no echo after applying", modDate() == afterApply)

// Both changed; the remote one is older: this Mac wins, the remote one is backed up.
Prefs.showSplash = false
Sync.check()   // written right away, like the app does within a second
tick()
writeRemote(splash: true, takeBack: false, at: Date().addingTimeInterval(-3600))
Prefs.takeBackExtensions = false  // a local change the app hasn't synced yet...
UserDefaults.standard.set(Date(), forKey: "sync.localChangedAt")  // ...noticed just now
let b2 = backups().count
Sync.check()
expect("conflict, local newer: local kept", Prefs.showSplash == false)
expect("conflict, local newer: file is this Mac's", fileConfig()?.splash == false)
expect("conflict, local newer: remote backed up", backups().count == b2 + 1)

// Both changed; the remote one is newer: it wins.
Prefs.showSplash = true
UserDefaults.standard.set(Date().addingTimeInterval(-3600), forKey: "sync.localChangedAt")
tick()
writeRemote(splash: false, takeBack: true, at: Date())
Sync.check()
expect("conflict, remote newer: remote applied", Prefs.showSplash == false && Prefs.takeBackExtensions == true)

// A broken file is reported, not applied, and not overwritten until there's a local change.
tick()
try! Data("{ not json".utf8).write(to: Sync.file)
Sync.check()
expect("broken file: error shown", Sync.lastError?.contains("problem") == true, Sync.lastError ?? "nil")
expect("broken file: settings unchanged", Prefs.showSplash == false)
expect("broken file: left alone", (try? String(contentsOf: Sync.file, encoding: .utf8)) == "{ not json")
Prefs.showSplash = true
Sync.check()
expect("broken file: replaced by the next change here", fileConfig()?.splash == true)
expect("broken file: error cleared", Sync.lastError == nil)

// An iCloud placeholder (newer version not downloaded yet) is never overwritten.
try! fm.removeItem(at: Sync.file)
let placeholder = Sync.folder.appendingPathComponent(".Choose With Settings.json.icloud")
try! Data().write(to: placeholder)
Prefs.showSplash = false
Sync.check()
expect("placeholder: no write while downloading", !fm.fileExists(atPath: Sync.file.path))
try! fm.removeItem(at: placeholder)
Sync.check()
expect("file deleted: recreated from this Mac", fileConfig()?.splash == false)

// A huge or odd file is refused like Import.
try! Data(count: 2_000_000).write(to: Sync.file)
Sync.check()
expect("oversized file: refused", Sync.lastError != nil, "no error")
expect("oversized file: left alone", (try? Data(contentsOf: Sync.file))?.count == 2_000_000)
Prefs.showSplash.toggle()
Sync.check()
expect("oversized file: replaced by the next change here", fileConfig() != nil && Sync.lastError == nil)

// Only the newest backups are kept.
for i in 0..<14 { Prefs.showSplash = i % 2 == 0; tick(); writeRemote(splash: i % 2 != 0, takeBack: false); Sync.check() }
expect("backups pruned to \(Sync.backupsKept)", backups().count == Sync.backupsKept, "\(backups().count)")

// Turning off stops syncing and leaves the file.
Sync.disable()
let lastFile = modDate()
Prefs.showSplash.toggle()
Sync.check()
expect("off: no more writes", modDate() == lastFile)
expect("off: file stays", fm.fileExists(atPath: Sync.file.path))

print(failures == 0 ? "\nALL PASSED" : "\n\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
