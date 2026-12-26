import Foundation
import HistaclockCore
import Observation
import SwiftUI
import UIKit
import UserNotifications

struct Toast: Equatable {
    let id = UUID()
    let message: String
    var undo: FinishReceipt?
}

/// Holds the journal and saves it to a file on the phone.
@MainActor @Observable
final class Store {
    static let shared = Store()

    private(set) var journal = Journal()
    private(set) var toast: Toast?
    private(set) var loadFailed = false
    /// Goes up after a successful change, to trigger a haptic.
    private(set) var successCount = 0
    private let url = URL.documentsDirectory.appending(path: "journal.json")

    private init() {
        load()
        #if DEBUG
        // Sample data for screenshots. It is only saved if something is changed.
        if Demo.screen != nil {
            journal = Demo.journal()
            loadFailed = false
        }
        #endif
    }

    /// The saved file exactly as it is, for when it can't be read.
    var savedFile: Data? { try? Data(contentsOf: url) }

    /// Returns false when nothing may be changed.
    @discardableResult
    func update(_ message: String? = nil, haptic: Bool = true, _ change: (inout Journal) -> Void) -> Bool {
        guard !loadFailed else {
            show(String(localized: "Your saved file couldn't be read, so nothing is being changed. Restore from an export."))
            return false
        }
        change(&journal)
        guard save() else { return false }
        if haptic { successCount += 1 }
        if let message { show(message) }
        return true
    }

    func finish(_ id: UUID, tossed: Bool) {
        var receipt: FinishReceipt?
        guard update(nil, { receipt = $0.finishTub(id, tossed: tossed, at: .now) }), let receipt else { return }
        show(tossed ? String(localized: "Logged as tossed.") : String(localized: "Logged as eaten."), undo: receipt)
    }

    func undo(_ receipt: FinishReceipt) {
        toast = nil
        update(String(localized: "Undone.")) { $0.undoFinish(receipt) }
    }

    func restore(from data: Data) {
        do {
            let restored = try Transfer.journal(from: data)
            backup("before-restore")
            journal = restored
            loadFailed = false
            if save() { show(String(localized: "Restored.")) }
        } catch {
            show(String(localized: "That file isn't a \(AppInfo.name) JSON export."))
        }
    }

    /// Removes the journal, every backup and export copy, and the reminders.
    func eraseAll() {
        let files = FileManager.default
        for folder in [URL.documentsDirectory, URL.temporaryDirectory] {
            let found = (try? files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            for file in found where file.lastPathComponent.hasPrefix("journal") || file.lastPathComponent.hasPrefix("histaclock") {
                try? files.removeItem(at: file)
            }
        }
        journal = Journal()
        loadFailed = false
        Reminders.settings = ReminderSettings()
        // Delivered notifications can name a dish.
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        Reminders.reschedule(journal)
        show(String(localized: "All data deleted."))
    }

    func show(_ message: String, undo: FinishReceipt? = nil) {
        let shown = Toast(message: message, undo: undo)
        toast = shown
        AccessibilityNotification.Announcement(message).post()
        // Leave more time to reach the Undo button.
        let seconds: Double = undo == nil ? 3 : (UIAccessibility.isVoiceOverRunning ? 30 : 7)
        Task {
            try? await Task.sleep(for: .seconds(seconds))
            if toast?.id == shown.id { toast = nil }
        }
    }

    /// Call when the app comes forward, so the next days are planned from today.
    func refreshReminders() {
        if !loadFailed { Reminders.reschedule(journal) }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return }
        // Keep a copy of the data before an updated app first touches it.
        let version = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
        if UserDefaults.standard.string(forKey: "dataVersion") != version {
            backup("before-\(version)")
            UserDefaults.standard.set(version, forKey: "dataVersion")
        }
        do {
            journal = try Transfer.journal(from: Data(contentsOf: url))
        } catch {
            loadFailed = true
        }
    }

    private func backup(_ suffix: String) {
        let copy = URL.documentsDirectory.appending(path: "journal-\(suffix).json")
        try? FileManager.default.removeItem(at: copy)
        try? FileManager.default.copyItem(at: url, to: copy)
    }

    private func save() -> Bool {
        do {
            try Transfer.json(journal).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            Reminders.reschedule(journal)
            HistaclockShortcuts.updateAppShortcutParameters()
            return true
        } catch {
            show(String(localized: "Couldn't save. Check that the phone has free space."))
            return false
        }
    }
}
