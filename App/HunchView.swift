import HistaclockCore
import SwiftUI

struct HunchView: View {
    @Environment(Store.self) private var store
    @State private var showTest = false

    var body: some View {
        let hunch = store.journal.hunch()
        Group {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "Your off days so far")).sectionHeading()
                Text(hunch.offDays.formatted()).font(.largeTitle.bold())
                if hunch.offWithoutClockedFood > 0 {
                    Text(String(localized: "\(hunch.offWithoutClockedFood) off days had no clocked food before them, so food age isn't the whole story."))
                        .font(.subheadline)
                }
            }
            .card()
            .accessibilityElement(children: .combine)
            if hunch.isWorthShowing {
                VStack(alignment: .leading, spacing: 10) {
                    Badge(text: String(localized: "Hunch, not proof"), symbol: "questionmark.circle.fill",
                          background: Band.soon.badge.background, foreground: Band.soon.badge.text)
                    Text(String(localized: "Leftovers past about \(Int(Hunch.oldHours)) fridge-hours came first on off days: \(hunch.offAfterOld) of \(hunch.offDays). On fine days: \(hunch.fineAfterOld) of \(hunch.fineDays)."))
                        .font(.headline)
                    Button(showTest ? String(localized: "Hide the freezer test") : String(localized: "Test it with the freezer test")) {
                        showTest.toggle()
                    }
                    .buttonStyle(PrimaryButton())
                }
                .card()
                if showTest {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(String(localized: "Freezer test")).font(.headline)
                        Text(String(localized: "1. From your next batch, freeze one tub on day 0 and one on day 2. Have someone label them A and B and keep which is which hidden."))
                        Text(String(localized: "2. Eat them on days off, any order, over 2 to 4 weeks."))
                        Text(String(localized: "3. Check in as usual, then ask which was which."))
                        Text(String(localized: "A few weeks may not give a clear answer. Don't do this with fish, seafood or mince."))
                            .font(.subheadline.weight(.semibold))
                    }
                    .card()
                }
            } else {
                VStack(spacing: Space.medium) {
                    TubMascot(level: 0.4, face: store.journal.isFlareDay(.now) ? .quiet : .meh, band: .soon)
                        .accessibilityHidden(true)
                    Text(String(localized: "No hunch yet. It takes at least \(Hunch.minimumDays) off days and \(Hunch.minimumDays) fine days, and a real difference between them."))
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .card()
            }
        }
        .page(String(localized: "Hunches"))
    }
}
