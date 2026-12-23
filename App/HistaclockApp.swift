import HistaclockCore
import SwiftUI

@main
struct HistaclockApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(Store.shared)
                .fontDesign(.rounded)
                .tint(.brand)
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("onboardingDone") private var onboardingDone = false

    var body: some View {
        Group {
            if onboardingDone {
                tabs
            } else {
                OnboardingView { onboardingDone = true }
            }
        }
        .task { store.refreshReminders() }
        .sensoryFeedback(.success, trigger: store.successCount)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.refreshReminders() }
        }
    }

    private var tabs: some View {
        TabView {
            NavigationStack { FridgeView() }.tabItem { Label(String(localized: "Fridge"), systemImage: "refrigerator") }
            NavigationStack { CheckInView() }.tabItem { Label(String(localized: "Check in"), systemImage: "heart.text.square") }
            NavigationStack { HunchView() }.tabItem { Label(String(localized: "Hunches"), systemImage: "lightbulb") }
            NavigationStack { FoodsView() }.tabItem { Label(String(localized: "Foods back"), systemImage: "leaf") }
        }
        .overlay(alignment: .bottom) {
            ZStack {
                if let toast = store.toast {
                    ToastView(toast: toast)
                        .padding(.horizontal, Space.page).padding(.bottom, 60)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.2), value: store.toast)
        }
    }
}

struct ToastView: View {
    @Environment(Store.self) private var store
    let toast: Toast

    var body: some View {
        HStack(spacing: Space.medium) {
            Text(toast.message).font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
            if let receipt = toast.undo {
                Button(String(localized: "Undo")) { store.undo(receipt) }
                    .font(.subheadline.weight(.bold))
                    .underline()
                    .frame(minWidth: 44, minHeight: 44)
            }
        }
        .foregroundStyle(Color.inverse)
        .padding(.horizontal, 14).padding(.vertical, 6)
        .frame(minHeight: 52)
        .background(Color.ink, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
    }
}
