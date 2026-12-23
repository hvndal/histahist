import HistaclockCore
import SwiftUI

struct HunchView: View {
    @Environment(Store.self) private var store
    @State private var showTest = false

    var body: some View {
        let hunch = store.journal.hunch()
        Group {
            VStack(alignment: .leading, spacing: 6) {
                Text("Your off days so far").font(.footnote.weight(.semibold)).foregroundStyle(Color.muted)
                Text("\(hunch.offDays)").font(.largeTitle.bold())
                if hunch.offWithoutClockedFood > 0 {
                    Text("\(hunch.offWithoutClockedFood) had no clocked food before them, so food age isn't the whole story.")
                        .font(.subheadline)
                }
            }
            .card()
            if hunch.isWorthShowing {
                VStack(alignment: .leading, spacing: 10) {
                    Badge(text: "Hunch, not proof", background: Color(0xFEF3C7), foreground: Color(0x78350F))
                    Text("Leftovers past about 24 fridge-hours came before \(hunch.offAfterOld) of \(hunch.offDays) off days, and before \(hunch.fineAfterOld) of \(hunch.fineDays) fine days.")
                        .font(.headline)
                    Button(showTest ? "Hide the freezer test" : "Test it with the freezer test") { showTest.toggle() }
                        .buttonStyle(PrimaryButton())
                }
                .card()
                if showTest {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Freezer test").font(.headline)
                        Text("1. From your next batch, freeze one tub on day 0 and one on day 2. Have someone label them A and B and keep which is which hidden.")
                        Text("2. Eat them on days off, any order, over 2 to 4 weeks.")
                        Text("3. Check in as usual, then ask which was which.")
                        Text("A few weeks may not give a clear answer. Don't do this with fish, seafood or mince.")
                            .font(.subheadline).foregroundStyle(Color(0x0C4A6E))
                    }
                    .card()
                }
            } else {
                Text("No hunch yet. It takes at least \(Hunch.minimumDays) off days and \(Hunch.minimumDays) fine days, and a real difference between them.")
                    .font(.subheadline).foregroundStyle(Color.muted).card()
            }
        }
        .page("Hunches")
    }
}
