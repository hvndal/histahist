import SwiftUI

/// Hunches and foods back share one tab.
struct InsightsView: View {
    @State var showFoods = false

    var body: some View {
        Group {
            Picker(String(localized: "Insights"), selection: $showFoods) {
                Text(String(localized: "Hunches")).tag(false)
                Text(String(localized: "Foods back")).tag(true)
            }
            .pickerStyle(.segmented)
            if showFoods { FoodsView() } else { HunchView() }
        }
        .page(String(localized: "Insights"))
    }
}
