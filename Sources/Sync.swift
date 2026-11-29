// iCloud Drive sync: keeps one settings file (the same JSON as Export) in
// iCloud Drive, and keeps every Mac where sync is on in step with it.
//
// How changes are told apart, per Mac:
//   - local change:  this Mac's settings differ from what they were after the last sync
//   - remote change: the file differs from the last version this Mac read or wrote
// Local only → write the file. Remote only → apply it. Both → the newer one wins.
// Before anything is replaced, the version being replaced is saved as a backup.
//
// The file is untrusted input, read and validated exactly like Import. Per-Mac
// state (sync on/off, Start at login, which app each extension goes back to)
// never leaves this Mac.

import AppKit
import CryptoKit

enum Sync {
    enum Source { case iCloud, thisMac }

    // MARK: Where

    /// For tests: folders to use instead of iCloud Drive and Application Support.
    static var folderOverride: URL?
    static var backupsOverride: URL?

    /// Posted when the sync status changes (for Settings).
    static let changedNotice = Notification.Name("ChooseWithSyncChanged")

    static var iCloudDrive: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs", isDirectory: true)
    }
    static var folder: URL { folderOverride ?? iCloudDrive.appendingPathComponent("Choose With", isDirectory: true) }
    static var file: URL { folder.appendingPathComponent("Choose With Settings.json") }

    /// iCloud Drive is turned on for this Mac's user.
    static var isAvailable: Bool {
        folderOverride != nil || FileManager.default.fileExists(atPath: iCloudDrive.path)
    }

    static var backupsFolder: URL {
        backupsOverride ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Choose With/Backups", isDirectory: true)
    }
    static let backupsKept = 10

    // MARK: State (per Mac, in this Mac's preferences only)

    private static let d = UserDefaults.standard
    static var isEnabled: Bool {
        get { d.bool(forKey: "sync.enabled") }
        set { d.set(newValue, forKey: "sync.enabled"); NotificationCenter.default.post(name: .owpPrefsChanged, object: nil) }
    }
    private static var lastFileHash: String? {
        get { d.string(forKey: "sync.fileHash") } set { d.set(newValue, forKey: "sync.fileHash") }
    }
    private static var lastLocal: Data? {
        get { d.data(forKey: "sync.local") } set { d.set(newValue, forKey: "sync.local") }
    }
    private static var localChangedAt: Date? {
        get { d.object(forKey: "sync.localChangedAt") as? Date } set { d.set(newValue, forKey: "sync.localChangedAt") }
    }
    /// For Settings: when the last sync happened, and which Mac the settings came from.
    static var lastSyncAt: Date? {
        get { d.object(forKey: "sync.lastAt") as? Date } set { d.set(newValue, forKey: "sync.lastAt") }
    }
    static var lastSyncFrom: String? {
        get { d.string(forKey: "sync.lastFrom") } set { d.set(newValue, forKey: "sync.lastFrom") }
    }
    static var lastError: String? {
        get { d.string(forKey: "sync.error") }
        set {
            d.set(newValue, forKey: "sync.error")
            NotificationCenter.default.post(name: changedNotice, object: nil)
        }
    }

    /// "Synced today at 10:44 · from Studio Mac", or the last problem.
    static var statusText: String {
        if let lastError { return lastError }
        guard let at = lastSyncAt else { return "Not synced yet." }
        var text = "Synced " + Notifier.when(at)
        if let from = lastSyncFrom { text += " · from " + from }
        return text
    }

    // MARK: Turning it on and off

    enum Remote {
        case none                                   // no settings in iCloud Drive yet
        case same                                   // matches this Mac
        case different(ChooseWithConfig, [String])  // with what using it would change
        case unreadable(String)
    }

    /// What's in iCloud Drive now, compared with this Mac. For the turn-on question.
    static func remoteState() -> Remote {
        do {
            guard let data = try readFile() else { return .none }
            let config = try ConfigIO.load(data)
            let changes = ConfigIO.changes(config)
            return changes.isEmpty ? .same : .different(config, changes)
        } catch {
            return .unreadable(error.localizedDescription)
        }
    }

    /// Turns sync on. `keep` decides which settings win when iCloud Drive already
    /// has different ones. Returns an error message, if any.
    @discardableResult
    static func enable(keep: Source) -> String? {
        guard isAvailable else { return "iCloud Drive isn’t turned on for this Mac." }
        lastError = nil
        let error: String?
        if keep == .iCloud, let data = try? readFile() {
            error = applyRemote(data)
        } else {
            if let old = try? readFile() { backup(old, "iCloud settings before this Mac’s replaced them") }
            error = writeLocal()
        }
        if error == nil { isEnabled = true }
        return error
    }

    static func disable() {
        isEnabled = false
        lastError = nil
    }

    // MARK: Checking

    /// Brings this Mac and the file in step. Cheap when nothing changed.
    static func check() {
        guard isEnabled, isAvailable else { return }
        let local = fingerprint()
        let localChanged = local != lastLocal
        if localChanged, localChangedAt == nil { localChangedAt = Date() }

        if isWaitingForDownload() { return }   // don't overwrite a version that's still arriving
        let data: Data
        do {
            guard let found = try readFile() else {
                // No file (first Mac, or it was deleted): this Mac's settings become it.
                _ = writeLocal()
                return
            }
            data = found
        } catch {
            // Can't be read safely (too large, not a regular file): report it, and
            // replace it only when there's a change here to save.
            let marker = "unreadable " + error.localizedDescription
            if localChanged, lastFileHash == marker { _ = writeLocal(); return }
            lastFileHash = marker
            lastError = "The settings in iCloud Drive have a problem: " + error.localizedDescription
            return
        }
        let remoteChanged = hash(data) != lastFileHash

        switch (localChanged, remoteChanged) {
        case (false, false):
            return
        case (true, false):
            _ = writeLocal()
        case (false, true):
            _ = applyRemote(data)
        case (true, true):
            // Both changed since the last sync: keep the newer, back up the other.
            let remoteDate = (try? ConfigIO.load(data))?.info?.exportedAt.flatMap { ISO8601DateFormatter().date(from: $0) }
            if let remoteDate, remoteDate > (localChangedAt ?? .distantPast) {
                _ = applyRemote(data)
            } else {
                backup(data, "iCloud settings replaced by a newer change on this Mac")
                _ = writeLocal()
            }
        }
    }

    // MARK: Writing and applying

    private static func writeLocal() -> String? {
        do {
            let data = try ConfigIO.exportData()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var coordError: NSError?
            var writeError: Error?
            NSFileCoordinator(filePresenter: SyncWatcher.shared).coordinate(writingItemAt: file, options: .forReplacing, error: &coordError) { url in
                do { try data.write(to: url, options: .atomic) } catch { writeError = error }
            }
            if let e = writeError ?? coordError { throw e }
            lastFileHash = hash(data)
            settled(from: nil)
            return nil
        } catch {
            lastError = "Couldn’t save to iCloud Drive: " + error.localizedDescription
            return lastError
        }
    }

    private static func applyRemote(_ data: Data) -> String? {
        let config: ChooseWithConfig
        do {
            config = try ConfigIO.load(data)
        } catch {
            // Leave the file alone (it may be mid-edit); try again when it changes.
            lastFileHash = hash(data)
            lastError = "The settings in iCloud Drive have a problem: " + error.localizedDescription
            return lastError
        }
        let changes = ConfigIO.changes(config)
        var errors: [String] = []
        if !changes.isEmpty {
            if let mine = try? ConfigIO.exportData() { backup(mine, "this Mac’s settings before iCloud settings replaced them") }
            errors = ConfigIO.apply(config)
            Notifier.synced(from: config.info?.computer, changes: changes)
        }
        lastFileHash = hash(data)
        settled(from: config.info?.computer)
        if !errors.isEmpty { lastError = errors.joined(separator: "\n") }
        return errors.isEmpty ? nil : lastError
    }

    /// Records that this Mac and the file are in step.
    private static func settled(from computer: String?) {
        lastLocal = fingerprint()
        localChangedAt = nil
        lastSyncAt = Date()
        lastSyncFrom = computer.flatMap { $0 == ConfigIO.computerName() ? nil : $0 } ?? "this Mac"
        lastError = nil
    }

    // MARK: Pieces

    /// This Mac's synced settings in a stable form, to tell when they change.
    static func fingerprint() -> Data {
        var c = ConfigIO.current()
        c.extensions.sort()
        if let apps = c.apps {
            var clean: [String: ChooseWithConfig.Apps] = [:]
            for (ext, entry) in apps {
                let order = entry.order?.isEmpty == false ? entry.order : nil
                let hidden = entry.hidden?.isEmpty == false ? entry.hidden?.sorted() : nil
                if order != nil || hidden != nil { clean[ext] = .init(order: order, hidden: hidden) }
            }
            c.apps = clean.isEmpty ? nil : clean
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(c)) ?? Data()
    }

    static func hash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// The file's contents, nil if there's none, or an error if it can't be read
    /// safely (the same checks as Import).
    private static func readFile() throws -> Data? {
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        return try ConfigIO.read(file)
    }

    /// iCloud Drive has a newer version that isn't on this Mac yet. Asks for it.
    private static func isWaitingForDownload() -> Bool {
        let fm = FileManager.default
        let placeholder = folder.appendingPathComponent("." + file.lastPathComponent + ".icloud")
        let status = (try? file.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]))?.ubiquitousItemDownloadingStatus
        let waiting = fm.fileExists(atPath: placeholder.path) || (status != nil && status != .current)
        if waiting { try? fm.startDownloadingUbiquitousItem(at: file) }
        return waiting
    }

    /// Saves a replaced version where Import can bring it back. Keeps the newest few.
    private static func backup(_ data: Data, _ what: String) {
        let fm = FileManager.default
        try? fm.createDirectory(at: backupsFolder, withIntermediateDirectories: true)
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH-mm-ss"
        let name = "Choose With Settings - " + f.string(from: Date()) + " - " + what + ".json"
        try? data.write(to: backupsFolder.appendingPathComponent(name), options: .atomic)
        let all = (try? fm.contentsOfDirectory(at: backupsFolder, includingPropertiesForKeys: [.contentModificationDateKey]))?
            .filter { $0.pathExtension == "json" }
            .sorted { (a, b) in
                let da = (try? a.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let db = (try? b.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return da > db
            } ?? []
        for old in all.dropFirst(backupsKept) { try? fm.removeItem(at: old) }
    }
}

/// Runs checks while the app is open: when the file changes (iCloud reports it),
/// when settings change here, when the app becomes active, and every minute.
final class SyncWatcher: NSObject, NSFilePresenter {
    static let shared = SyncWatcher()

    var presentedItemURL: URL? { Sync.folder }
    let presentedItemOperationQueue = OperationQueue.main

    private var timer: Timer?
    private var pending: DispatchWorkItem?
    private var observers: [NSObjectProtocol] = []
    private var presenting = false

    func start() {
        guard observers.isEmpty else { return }
        observers.append(NotificationCenter.default.addObserver(forName: .owpPrefsChanged, object: nil, queue: .main) { [weak self] _ in
            self?.update()
            self?.schedule()
        })
        observers.append(NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.schedule()
        })
        update()
    }

    /// Starts or stops watching to match the switch.
    private func update() {
        if Sync.isEnabled {
            if !presenting { NSFileCoordinator.addFilePresenter(self); presenting = true }
            if timer == nil {
                let t = Timer(timeInterval: 60, repeats: true) { [weak self] _ in self?.schedule() }
                t.tolerance = 15
                RunLoop.main.add(t, forMode: .default)   // never while the popup menu is open
                timer = t
                schedule()
            }
        } else {
            if presenting { NSFileCoordinator.removeFilePresenter(self); presenting = false }
            timer?.invalidate(); timer = nil
        }
    }

    /// Coalesces bursts of changes into one check.
    func schedule() {
        pending?.cancel()
        let work = DispatchWorkItem { Sync.check() }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    func presentedSubitemDidChange(at url: URL) { schedule() }
    func presentedItemDidChange() { schedule() }
}
