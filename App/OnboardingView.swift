import HistaclockCore
import SwiftUI

/// A short introduction. The not-medical-advice step cannot be skipped.
struct OnboardingView: View {
    private enum Step: Int, CaseIterable { case welcome, scope, safety, reminders, firstBatch }

    var replay = false
    let finish: () -> Void

    @Environment(Store.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("disclaimerAccepted") private var accepted = false
    @State private var step = Step.welcome
    @State private var agreed = false
    @State private var addingBatch = false
    @AccessibilityFocusState private var headingFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: Space.large) {
                HStack {
                    Text(String(localized: "Step \(step.rawValue + 1) of \(Step.allCases.count)"))
                        .font(.footnote.weight(.bold)).foregroundStyle(Color.muted)
                    Spacer()
                    if replay {
                        Button(String(localized: "Close"), action: finish).frame(minWidth: 44, minHeight: 44)
                    }
                }
                content.transition(.opacity)
            }
            .padding(Space.page)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Space.small) { buttons }
                .padding(.horizontal, Space.page).padding(.vertical, Space.medium)
                .background(Color.page)
        }
        .background(Color.page)
        .foregroundStyle(Color.ink)
        .sheet(isPresented: $addingBatch) { BatchView(onSaved: finish) }
    }

    @ViewBuilder private var content: some View {
        switch step {
        case .welcome:
            mascots
            heading(String(localized: "Know what to eat first"))
            Text(String(localized: "Log a batch when you finish cooking. \(AppInfo.name) keeps a clock on each tub and puts the oldest one you should use at the top."))
                .multilineTextAlignment(.center)
        case .scope:
            heading(String(localized: "What it does, and what it doesn't"))
            VStack(alignment: .leading, spacing: Space.medium) {
                Label(String(localized: "Estimates how much a dish has aged."), systemImage: "checkmark.circle.fill")
                Label(String(localized: "Saves quick check-ins and shows cautious hunches."), systemImage: "checkmark.circle.fill")
                Label(String(localized: "Does not measure histamine."), systemImage: "xmark.circle.fill")
                Label(String(localized: "Does not diagnose or treat anything. It is not medical advice."), systemImage: "xmark.circle.fill")
            }
            .card()
            if !accepted {
                Toggle(isOn: $agreed) {
                    Text(String(localized: "I understand this is not medical advice")).font(.headline)
                }
                .card()
            }
        case .safety:
            heading(String(localized: "Safety comes first"))
            SafetyFacts().card()
        case .reminders:
            heading(String(localized: "Want a nudge?"))
            Text(String(localized: "Both are optional. You can change them in Settings."))
                .multilineTextAlignment(.center)
            ReminderControls()
        case .firstBatch:
            mascots
            heading(String(localized: "Start your first batch"))
            Text(String(localized: "Cooked something? Log it now with its real time. Otherwise do it after your next cook."))
                .multilineTextAlignment(.center)
        }
    }

    @ViewBuilder private var buttons: some View {
        switch step {
        case .welcome:
            Button(String(localized: "Next")) { go(.scope) }.buttonStyle(PrimaryButton())
            if !replay { skip(String(localized: "Skip intro")) { go(accepted ? .firstBatch : .scope) } }
        case .scope:
            Button(String(localized: "Continue")) {
                accepted = true
                go(.safety)
            }
            .buttonStyle(PrimaryButton())
            .disabled(!accepted && !agreed)
        case .safety:
            Button(String(localized: "Got it")) { go(.reminders) }.buttonStyle(PrimaryButton())
        case .reminders:
            Button(String(localized: "Next")) { go(.firstBatch) }.buttonStyle(PrimaryButton())
        case .firstBatch:
            Button(String(localized: "Log a batch")) { addingBatch = true }.buttonStyle(PrimaryButton())
            skip(replay ? String(localized: "Done") : String(localized: "Skip for now"), action: finish)
        }
    }

    private var mascots: some View {
        // Replaying this on a flare day must not bring out cheerful faces.
        let flareDay = store.journal.isFlareDay(.now)
        return HStack(alignment: .bottom, spacing: Space.small) {
            TubMascot(level: 0.2, face: MascotFace(band: .fresh, flareDay: flareDay), band: .fresh, size: 72)
            TubMascot(level: 0.65, face: MascotFace(band: .soon, flareDay: flareDay), band: .soon, size: 96)
            TubMascot(level: 0.95, face: MascotFace(band: .toss, flareDay: flareDay), band: .toss, size: 72)
        }
        .padding(.vertical, Space.large)
        .accessibilityHidden(true)
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.title.bold()).multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
            .accessibilityFocused($headingFocused)
    }

    private func skip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action).font(.subheadline.weight(.bold)).frame(maxWidth: .infinity, minHeight: 44)
    }

    private func go(_ next: Step) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { step = next }
        headingFocused = true
    }
}
