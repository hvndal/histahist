import SwiftUI

@main
struct HistaclockApp: App {
    var body: some Scene {
        WindowGroup { RootView().environment(Store.shared) }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store

    var body: some View {
        TabView {
            NavigationStack { FridgeView() }.tabItem { Label("Fridge", systemImage: "refrigerator") }
            NavigationStack { CheckInView() }.tabItem { Label("Check in", systemImage: "face.smiling") }
            NavigationStack { HunchView() }.tabItem { Label("Hunches", systemImage: "lightbulb") }
            NavigationStack { FoodsView() }.tabItem { Label("Foods back", systemImage: "leaf") }
        }
        .tint(.brand)
        .overlay(alignment: .bottom) {
            if let toast = store.toast {
                Text(toast).font(.subheadline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                    .background(Color.ink, in: RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal, 20).padding(.bottom, 64)
            }
        }
    }
}
