// macOS notifications for automatic take-backs and for settings synced from
// another Mac. Quiet (no sound) and grouped. Permission is requested when the user
// turns on "Take extensions back" or sync, which is when they're needed.

import Foundation
import UserNotifications

enum Notifier {
    /// Notifications need the app bundle (not a bare test binary).
    private static var canNotify: Bool { Bundle.main.bundleIdentifier != nil }

    static func requestPermission() {
        guard canNotify else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
    }

    /// One notification per check, however many extensions were taken back.
    static func tookBack(_ items: [(ext: String, app: String)]) {
        guard canNotify, let first = items.first else { return }
        let content = UNMutableNotificationContent()
        if items.count == 1 {
            content.title = "Took back ." + first.ext
            content.body = first.app + " had made itself the default. ." + first.ext + " files show the Choose With menu again."
        } else {
            content.title = "Took back \(items.count) extensions"
            content.body = items.map { "." + $0.ext + " from " + $0.app }.joined(separator: ", ")
        }
        content.threadIdentifier = "take-back"
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    /// Settings arrived from another Mac through iCloud Drive and were applied.
    static func synced(from computer: String?, changes: [String]) {
        guard canNotify, !changes.isEmpty else { return }
        let content = UNMutableNotificationContent()
        content.title = "Settings updated" + (computer.map { " from " + $0 } ?? " from iCloud Drive")
        content.body = changes.prefix(3).joined(separator: "\n") + (changes.count > 3 ? "\n…" : "")
        content.threadIdentifier = "sync"
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    /// "14:02" today, otherwise a short date and time.
    static func when(_ date: Date) -> String {
        let f = DateFormatter()
        if Calendar.current.isDateInToday(date) {
            f.dateStyle = .none
        } else {
            f.dateStyle = .short
        }
        f.timeStyle = .short
        return f.string(from: date)
    }
}
