import HistaclockCore
import SwiftUI
import UniformTypeIdentifiers

struct DataView: View {
    @Environment(Store.self) private var store
    @State private var importing = false
    @State private var picked: Data?
    @State private var confirmingErase = false

    var body: some View {
        Group {
            VStack(alignment: .leading, spacing: 18) {
                // An unreadable file is exported untouched, never as an empty journal.
                ShareLink(String(localized: "Export everything (JSON)"),
                          item: file("histaclock.json",
                                     store.loadFailed ? store.savedFile : try? Transfer.json(store.journal)))
                if !store.loadFailed {
                    ShareLink(String(localized: "Export a spreadsheet (CSV)"),
                              item: file("histaclock.csv", Data(Transfer.csv(store.journal).utf8)))
                }
                Button { importing = true } label: {
                    Label(String(localized: "Import and restore a file"), systemImage: "square.and.arrow.down")
                }
                Text(String(localized: "A copy is kept before each update and each restore."))
                    .font(.footnote).foregroundStyle(Color.muted)
            }
            .font(.body.weight(.semibold))
            .card()
            Text(String(localized: "\(AppInfo.name) has no account and no server. Your data stays on this phone unless you export it. Device backups may include it."))
                .font(.subheadline).card()
            Button(role: .destructive) { confirmingErase = true } label: {
                Label(String(localized: "Delete all data"), systemImage: "trash").foregroundStyle(Color.warning)
            }
            .buttonStyle(SecondaryButton())
            .confirmationDialog(String(localized: "Delete every dish, check-in and food, and the backup copies? This can't be undone."),
                                isPresented: $confirmingErase, titleVisibility: .visible) {
                Button(String(localized: "Delete everything"), role: .destructive) { store.eraseAll() }
            }
        }
        .page(String(localized: "Your data"))
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            picked = try? Data(contentsOf: url)
        }
        .confirmationDialog(String(localized: "Replace everything on this phone with that file?"),
                            isPresented: Binding(get: { picked != nil }, set: { if !$0 { picked = nil } }),
                            titleVisibility: .visible, presenting: picked) { data in
            // `presenting` hands over the file; dismissing the dialog clears `picked`.
            Button(String(localized: "Replace"), role: .destructive) { store.restore(from: data) }
        }
    }

    private func file(_ name: String, _ data: Data?) -> URL {
        let url = URL.temporaryDirectory.appending(path: name)
        try? data?.write(to: url, options: .atomic)
        return url
    }
}
