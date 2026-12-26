import SwiftUI

/// One screen: what the app does, what it doesn't, and the safety limits. Accepting it is required.
struct OnboardingView: View {
    var replay = false
    let finish: () -> Void

    @AppStorage("disclaimerAccepted") private var accepted = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                LiquidOrb(level: 0.6, color: Color(0x1FA58E), emoji: "🍲", size: 150).padding(.top, 24)
                Text(String(localized: "Know what to eat first"))
                    .font(.largeTitle.bold()).multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                SafetyFacts().card()
                VStack(alignment: .leading, spacing: Space.medium) {
                    Label(String(localized: "Estimates how much a dish has aged."), systemImage: "checkmark.circle.fill")
                    Label(String(localized: "Does not measure histamine."), systemImage: "xmark.circle.fill")
                    Label(String(localized: "Does not diagnose or treat anything. It is not medical advice."), systemImage: "xmark.circle.fill")
                }
                .card()
            }
            .padding(Space.page)
        }
        .safeAreaInset(edge: .bottom) {
            Button(replay ? String(localized: "Done") : String(localized: "I understand this is not medical advice")) {
                accepted = true
                finish()
            }
            .buttonStyle(PrimaryButton())
            .padding(.horizontal, Space.page).padding(.vertical, Space.medium)
            .background(Color.page)
        }
        .background(AliveBackground())
        .foregroundStyle(Color.ink)
    }
}
