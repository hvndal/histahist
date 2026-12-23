import HistaclockCore
import SwiftUI

struct HistoryView: View {
    @Environment(Store.self) private var store

    var body: some View {
        let dishes = store.journal.history
        let flareDay = store.journal.isFlareDay(.now)
        LazyVStack(alignment: .leading, spacing: Space.medium) {
            if dishes.isEmpty {
                Text(String(localized: "Finished dishes show up here.")).card()
            }
            ForEach(dishes) { dish in
                let closed = dish.closedAt ?? .now
                HStack(spacing: 14) {
                    TubMascot(reading: HistaClock.read(dish, at: closed), flareDay: flareDay, size: 56)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(dish.displayName).font(.headline)
                        if let outcome = dish.outcome {
                            Label(outcome.label, systemImage: outcome.symbol).font(.subheadline)
                        }
                        Text(closed.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundStyle(Color.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .card()
                .accessibilityElement(children: .combine)
            }
        }
        .page(String(localized: "History"))
    }
}
