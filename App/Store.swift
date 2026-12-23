import Foundation
import HistaclockCore
import Observation

/// Holds the journal and saves it to a file on the phone.
@MainActor @Observable
final class Store {
    static let shared = Store()

    private(set) var journal = Journal()
    var toast: String?
    private(set) var loadFailed = false
    private let url = URL.documentsDirectory.appending(path: "journal.json")

    private init() { load() }

    func update(_ message: String? = nil, _ change: (inout Journal) -> Void) {
        guard !loadFailed else {
            show("Your saved file couldn't be read, so nothing is being changed. Restore from an export.")
            return
        }
        change(&journal)
        save()
        if let message { show(message) }
    }

    func restore(from data: Data) {
        do {
            let restored = try Transfer.journal(from: data)
            backup("before-restore")
            journal = restored
            loadFailed = false
            save()
            show("Restored.")
        } catch {
            show("That file isn't a Histaclock JSON export.")
        }
    }

    func show(_ message: String) {
        toast = message
        Task {
            try? await Task.sleep(for: .seconds(2.6))
            if toast == message { toast = nil }
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: url.path()) else { return }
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

    private func save() {
        do {
            try Transfer.json(journal).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            show("Couldn't save. Check that the phone has free space.")
        }
    }
}
