// Per-extension app lists: which apps can open an extension, the order the user set,
// and which apps they hid. Also crisp menu-sized app icons.

import AppKit
import UniformTypeIdentifiers

enum AppLists {
    private static let defaults = UserDefaults.standard

    /// Stable key for an app: its bundle ID, or its path if it has none.
    static func key(_ app: URL) -> String {
        Bundle(url: app)?.bundleIdentifier ?? app.path
    }

    static func name(_ app: URL) -> String {
        FileManager.default.displayName(atPath: app.path).replacingOccurrences(of: ".app", with: "")
    }

    /// Apps that can open files with this extension, in LaunchServices order,
    /// without duplicates and without Choose With itself.
    static func apps(forExtension ext: String) -> [URL] {
        guard let type = Registry.utType(forExtension: ext) else { return [] }
        return unique(NSWorkspace.shared.urlsForApplications(toOpen: type))
    }

    static func unique(_ apps: [URL]) -> [URL] {
        var seen = Set<String>()
        return apps.filter { app in
            let id = key(app)
            guard id.caseInsensitiveCompare(selfBundleID) != .orderedSame, !seen.contains(id) else { return false }
            seen.insert(id)
            return true
        }
    }

    // MARK: Saved customization

    private static func orderKey(_ ext: String) -> String { "order." + Registry.normalize(ext) }
    private static func hiddenKey(_ ext: String) -> String { "hidden." + Registry.normalize(ext) }

    static func isCustomized(_ ext: String) -> Bool {
        defaults.object(forKey: orderKey(ext)) != nil || defaults.object(forKey: hiddenKey(ext)) != nil
    }

    static func hidden(_ ext: String) -> Set<String> {
        Set(defaults.stringArray(forKey: hiddenKey(ext)) ?? [])
    }

    /// Saves an extension's app list. With `keepMissing` (the default), apps in the
    /// saved list that aren't installed on this Mac (from another Mac, through sync
    /// or import) keep their place and hidden state, since this Mac can't see them
    /// to reorder them. Import passes false: its list replaces this one as is.
    static func save(_ ext: String, order: [String], hidden: Set<String>, keepMissing: Bool = true) {
        var order = order, hidden = hidden
        if keepMissing {
            let installed = Set(apps(forExtension: ext).map(key))
            order = merge(saved: storedOrder(ext) ?? [], edited: order, installed: installed)
            hidden.formUnion(self.hidden(ext).filter { !installed.contains($0) })
        }
        defaults.set(order, forKey: orderKey(ext))
        defaults.set(Array(hidden).sorted(), forKey: hiddenKey(ext))
    }

    static func storedOrder(_ ext: String) -> [String]? {
        defaults.stringArray(forKey: orderKey(ext))
    }

    /// Apps in this extension's saved list that aren't installed on this Mac.
    static func missing(_ ext: String) -> [String] {
        let installed = Set(apps(forExtension: ext).map(key))
        var seen = Set<String>()
        return ((storedOrder(ext) ?? []) + hidden(ext).sorted()).filter { !installed.contains($0) && seen.insert($0).inserted }
    }

    /// The edited order (installed apps only) with the saved list's missing apps put
    /// back: each stays right after the installed app it followed before, or at the
    /// top if nothing installed came before it.
    ///
    ///   saved [Bambu*, Orca, Snap], edited [Snap, Orca]  →  [Bambu*, Snap, Orca]
    static func merge(saved: [String], edited: [String], installed: Set<String>) -> [String] {
        let editedSet = Set(edited)
        var after: [String: [String]] = [:]     // installed app → missing apps that followed it
        var top: [String] = []
        var anchor: String?
        for id in saved {
            if installed.contains(id) || editedSet.contains(id) {
                anchor = id
            } else if let a = anchor, editedSet.contains(a) {
                after[a, default: []].append(id)
            } else {
                top.append(id)
            }
        }
        var result = top
        for id in edited { result.append(id); result += after[id] ?? [] }
        var seen = Set<String>()
        return result.filter { seen.insert($0).inserted }
    }

    static func reset(_ ext: String) {
        defaults.removeObject(forKey: orderKey(ext))
        defaults.removeObject(forKey: hiddenKey(ext))
    }

    /// Puts apps in the saved order. Apps installed since then go at the end, shown.
    static func ordered(_ apps: [URL], ext: String) -> [URL] {
        guard let order = defaults.stringArray(forKey: orderKey(ext)) else { return apps }
        let rank = Dictionary(order.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a })
        return apps.enumerated().sorted { a, b in
            let ra = rank[key(a.element)] ?? Int.max, rb = rank[key(b.element)] ?? Int.max
            return ra != rb ? ra < rb : a.offset < b.offset
        }.map(\.element)
    }

    /// Splits apps into the ones shown in the menu and the hidden ones, both in order.
    static func arrange(_ apps: [URL], ext: String) -> (shown: [URL], hidden: [URL]) {
        let all = ordered(apps, ext: ext)
        let hiddenIDs = hidden(ext)
        return (all.filter { !hiddenIDs.contains(key($0)) }, all.filter { hiddenIDs.contains(key($0)) })
    }

    // MARK: Icons

    private static var iconCache: [String: NSImage] = [:]

    static func clearIconCache() { iconCache.removeAll() }

    /// The app's icon as a small bitmap image (1x and 2x pixels), sized for menus
    /// and lists.
    static func icon(_ app: URL, size: CGFloat = 16) -> NSImage {
        let cacheKey = "\(app.path)@\(size)"
        if let cached = iconCache[cacheKey] { return cached }
        let source = NSWorkspace.shared.icon(forFile: app.path)
        let image = NSImage(size: NSSize(width: size, height: size))
        for scale in [1, 2] {
            let px = Int(size) * scale
            guard let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0) else { continue }
            rep.size = NSSize(width: size, height: size)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            NSGraphicsContext.current?.imageInterpolation = .high
            source.draw(in: NSRect(x: 0, y: 0, width: size, height: size), from: .zero, operation: .sourceOver, fraction: 1)
            NSGraphicsContext.restoreGraphicsState()
            image.addRepresentation(rep)
        }
        iconCache[cacheKey] = image
        return image
    }
}
