import SwiftUI

/// Everything that matters today, on one screen.
struct HomeView: View {
    let chart: ComputedChart
    @State private var coming: [SignChange] = []

    private func color(_ level: Level) -> Color {
        level == .good ? .green : (level == .mixed ? .yellow : sindoor)
    }

    /// Major period, sub-period and sub-sub-period running now.
    private func running(_ date: Date) -> [DashaSlot] {
        func now(_ list: [DashaSlot]) -> DashaSlot? { list.first { $0.startDate <= date && date < $0.endDate } }
        guard let maha = now(chart.mahadashas) else { return [] }
        guard let antar = now(VedicAstrologyEngine.subPeriods(for: maha, childLevelName: "Antardasha")) else { return [maha] }
        guard let third = now(VedicAstrologyEngine.subPeriods(for: antar, childLevelName: "Pratyantar")) else { return [maha, antar] }
        return [maha, antar, third]
    }

    var body: some View {
        let today = Date()
        let engine = ForecastEngine(chart: chart)
        let forecast = engine.day(today)
        let ranked = forecast.areas.sorted { $0.score > $1.score }
        let periods = running(today)

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(today.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.subheadline).opacity(0.7)
                Text("Namaste, \(chart.profile.name)").font(.system(.largeTitle, design: .serif).bold())

                HStack(spacing: 14) {
                    Circle().fill(color(forecast.overall)).frame(width: 56, height: 56)
                        .shadow(color: color(forecast.overall).opacity(0.7), radius: 14)
                    VStack(alignment: .leading) {
                        Text(forecast.overall == .good ? "A supportive day" : forecast.overall == .mixed ? "A mixed day" : "Go gently today").font(.title3.bold())
                        if let best = ranked.first { Text("Strongest area: \(best.area.info.name)").font(.subheadline) }
                    }
                }.nightCard()

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(forecast.areas, id: \.area) { item in
                        HStack(spacing: 8) {
                            Circle().fill(color(Level.from(item.score))).frame(width: 12, height: 12)
                            Text(item.area.info.name).font(.subheadline)
                        }.nightCard()
                    }
                }

                if let weakest = ranked.last {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("One thing for today").font(.headline).foregroundColor(marigold)
                        Text(weakest.area.remedy).font(.subheadline)
                    }.nightCard()
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Your running periods").font(.headline).foregroundColor(marigold)
                    ForEach(Array(periods.enumerated()), id: \.offset) { i, slot in
                        let rating = engine.periodRating(periods.prefix(i + 1).map(\.lord))
                        HStack {
                            Circle().fill(color(rating.level)).frame(width: 10, height: 10)
                            Text(slot.lord.rawValue).bold()
                            Spacer()
                            Text("until \(slot.endDate.formatted(date: .abbreviated, time: .omitted))").opacity(0.7)
                        }.font(.subheadline)
                    }
                }.nightCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Coming up").font(.headline).foregroundColor(marigold)
                    ForEach(coming.sorted { $0.daysAhead < $1.daysAhead }.prefix(3)) { c in
                        HStack {
                            Text("\(c.graha.rawValue) enters \(c.rashi.name)")
                            Spacer()
                            Text(c.daysAhead == 1 ? "tomorrow" : "in \(c.daysAhead) days").opacity(0.7)
                        }.font(.subheadline)
                    }
                }.nightCard()

                Text("Colours compare with your own usual pattern. They are experimental, for reflection only.")
                    .font(.caption).opacity(0.6)
            }
            .padding()
        }
        .nightScreen()
        .task(id: chart.profile.id) { coming = SignChange.upcoming(for: chart) }
    }
}
