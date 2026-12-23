import HistaclockCore
import SwiftUI
import UniformTypeIdentifiers

struct DataView: View {
    @Environment(Store.self) private var store
    @State private var importing = false
    @State private var picked: Data?

    var body: some View {
        Group {
            VStack(alignment: .leading, spacing: 18) {
                ShareLink("Export everything (JSON)", item: file("histaclock.json", try? Transfer.json(store.journal)))
                ShareLink("Export a spreadsheet (CSV)", item: file("histaclock.csv", Data(Transfer.csv(store.journal).utf8)))
                Button("Import and restore a file") { importing = true }
                Text("A copy is kept before each update and each restore.").font(.footnote).foregroundStyle(Color.muted)
            }
            .card()
            Text("Histaclock has no account and no server. Your data stays on this phone unless you export it. Device backups may include it.")
                .font(.subheadline).card()
        }
        .page("Your data")
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            picked = try? Data(contentsOf: url)
        }
        .confirmationDialog("Replace everything on this phone with that file?",
                            isPresented: Binding(get: { picked != nil }, set: { if !$0 { picked = nil } }),
                            titleVisibility: .visible) {
            Button("Replace", role: .destructive) { if let picked { store.restore(from: picked) } }
        }
    }

    private func file(_ name: String, _ data: Data?) -> URL {
        let url = URL.temporaryDirectory.appending(path: name)
        try? data?.write(to: url, options: .atomic)
        return url
    }
}
