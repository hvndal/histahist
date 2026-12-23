import HistaclockCore
import SwiftUI
import UIKit

struct SettingsView: View {
    @State private var replaying = false

    var body: some View {
        Group {
            Text(String(localized: "Reminders")).sectionHeading()
            ReminderControls()
            Text(String(localized: "More")).sectionHeading()
            NavigationLink { DataView() } label: {
                row(String(localized: "Your data"), "externaldrive")
            }
            NavigationLink { FactorsView() } label: {
                row(String(localized: "Your factors"), "slider.horizontal.3")
            }
            Button { replaying = true } label: {
                row(String(localized: "Replay the introduction"), "play.circle")
            }
            NavigationLink { AboutView() } label: {
                row(String(localized: "About and disclaimer"), "info.circle")
            }
        }
        .buttonStyle(.plain)
        .page(String(localized: "Settings"))
        .fullScreenCover(isPresented: $replaying) {
            OnboardingView(replay: true) { replaying = false }
                .fontDesign(.rounded)
        }
    }

    private func row(_ title: String, _ symbol: String) -> some View {
        HStack(spacing: Space.medium) {
            Image(systemName: symbol).frame(width: 28).accessibilityHidden(true)
            Text(title).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.forward").accessibilityHidden(true)
        }
        .card()
        .contentShape(Rectangle())
    }
}

/// Used in Settings and in the introduction. Permission is asked only when a reminder is turned on.
struct ReminderControls: View {
    @Environment(Store.self) private var store
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var settings = Reminders.settings
    @State private var denied = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.medium) {
            Toggle(isOn: enabled(\.eatFirst)) {
                Text(String(localized: "What to eat first")).font(.headline)
            }
            if settings.eatFirst {
                DatePicker(String(localized: "Time"), selection: time(\.eatFirstMinutes), displayedComponents: .hourAndMinute)
                    .accessibilityLabel(String(localized: "Time for the eat-first reminder"))
            }
            Divider()
            Toggle(isOn: enabled(\.checkIn)) {
                Text(String(localized: "Evening check-in")).font(.headline)
            }
            if settings.checkIn {
                DatePicker(String(localized: "Time"), selection: time(\.checkInMinutes), displayedComponents: .hourAndMinute)
                    .accessibilityLabel(String(localized: "Time for the check-in reminder"))
            }
            if denied {
                Text(String(localized: "Notifications are off for \(AppInfo.name), so reminders can't appear."))
                    .font(.footnote.weight(.semibold)).foregroundStyle(Color.warning)
                Button(String(localized: "Open iPhone Settings")) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
                .frame(minHeight: 44)
            }
        }
        .card()
        .task(id: scenePhase) {
            if settings.eatFirst || settings.checkIn { denied = await Reminders.isDenied() }
        }
    }

    private func save() {
        Reminders.settings = settings
        store.refreshReminders()
    }

    private func enabled(_ key: WritableKeyPath<ReminderSettings, Bool>) -> Binding<Bool> {
        Binding {
            settings[keyPath: key]
        } set: { on in
            settings[keyPath: key] = on
            save()
            guard on else { return }
            Task { @MainActor in
                let granted = await Reminders.requestPermission()
                denied = !granted
                if !granted { settings[keyPath: key] = false }
                save()
            }
        }
    }

    private func time(_ key: WritableKeyPath<ReminderSettings, Int>) -> Binding<Date> {
        Binding {
            let minutes = settings[keyPath: key]
            return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            settings[keyPath: key] = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            save()
        }
    }
}

struct AboutView: View {
    var body: some View {
        Group {
            VStack(alignment: .leading, spacing: Space.medium) {
                Text(String(localized: "Not medical advice")).font(.headline)
                Text(String(localized: "\(AppInfo.name) does not measure histamine. It does not diagnose, treat or prevent any condition. Talk to a doctor before changing what you eat."))
            }
            .card()
            SafetyFacts().card()
            VStack(alignment: .leading, spacing: Space.medium) {
                Text(String(localized: "Privacy")).font(.headline)
                Text(String(localized: "No account, no server, no analytics. Your data stays on this phone unless you export it. Device backups may include it."))
            }
            .card()
            Text(String(localized: "Version \(AppInfo.version)")).font(.footnote).foregroundStyle(Color.muted)
        }
        .page(String(localized: "About and disclaimer"))
    }
}

struct SafetyFacts: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.medium) {
            Text(String(localized: "Food-safety limits")).font(.headline)
            Label(String(localized: "Toss cooked food left out more than 2 hours."), systemImage: "timer")
            Label(String(localized: "Toss leftovers after 4 days in the fridge."), systemImage: "calendar")
            Label(String(localized: "The clock can't see germs or spoilage. Food can be unsafe even when it shows fresh. If in doubt, throw it out."),
                  systemImage: "exclamationmark.triangle")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
