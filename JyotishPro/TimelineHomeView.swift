import SwiftUI

/// Life periods as one vertical line, with the running period opened up.
struct TimelineTabView: View {
    let chart: ComputedChart
    @State private var open: Int?

    var body: some View {
        let now = Date()
        let engine = ForecastEngine(chart: chart)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Your timeline").font(.system(.largeTitle, design: .serif).bold())
                Text("Tap a period to open it. Lights are experimental, based on your birth chart.").font(.subheadline).opacity(0.7).padding(.bottom, 16)
                ForEach(Array(chart.mahadashas.enumerated()), id: \.offset) { i, maha in
                    let current = maha.startDate <= now && now < maha.endDate
                    let expanded = open == i || (open == nil && current)
                    HStack(alignment: .top, spacing: 14) {
                        VStack(spacing: 0) {
                            Circle().fill(lightColor(engine.periodRating([maha.lord]).level)).frame(width: 14, height: 14)
                            Rectangle().fill(ivory.opacity(0.2)).frame(width: 2)
                        }
                        VStack(alignment: .leading, spacing: 8) {
                            Button { open = expanded ? -1 : i } label: {
                                VStack(alignment: .leading) {
                                    Text(maha.lord.rawValue + (current ? ", running now" : "")).font(.headline)
                                        .foregroundColor(current ? marigold : ivory)
                                    Text(range(maha)).font(.caption).opacity(0.7)
                                }
                            }
                            if current {
                                ProgressView(value: now.timeIntervalSince(maha.startDate), total: maha.endDate.timeIntervalSince(maha.startDate)).tint(marigold)
                            }
                            if expanded {
                                ForEach(VedicAstrologyEngine.subPeriods(for: maha, childLevelName: "Antardasha")) { PeriodRow(slot: $0, depth: 1, engine: engine, parents: [maha.lord]) }
                            }
                        }
                        .padding(.bottom, 20)
                    }
                }
            }
            .padding()
        }
        .foregroundColor(ivory)
        .background(ink.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
    }

    private func range(_ s: DashaSlot) -> String {
        let f = Date.FormatStyle.dateTime.month(.abbreviated).year()
        return "\(s.startDate.formatted(f)) to \(s.endDate.formatted(f))"
    }
}

/// One sub-period; tap to open the level below it.
struct PeriodRow: View {
    let slot: DashaSlot
    let depth: Int
    let engine: ForecastEngine
    let parents: [Graha]
    @State private var open = false

    var body: some View {
        let live = slot.startDate <= Date() && Date() < slot.endDate
        let f = Date.FormatStyle.dateTime.day().month(.abbreviated).year()
        let rating = engine.periodRating(parents + [slot.lord])
        VStack(alignment: .leading, spacing: 6) {
            Button { open.toggle() } label: {
                HStack {
                    if depth < 3 { Circle().fill(lightColor(rating.level)).frame(width: 10, height: 10) }
                    Text(slot.lord.rawValue).bold()
                    Spacer()
                    Text("\(slot.startDate.formatted(f)) to \(slot.endDate.formatted(f))")
                    if depth < 3 { Image(systemName: open ? "chevron.down" : "chevron.right") }
                }
                .font(.caption).foregroundColor(ivory)
                .padding(8)
                .background(live ? marigold.opacity(0.25) : panel, in: RoundedRectangle(cornerRadius: 10))
            }
            if open && depth < 3 {
                Text("\(rating.level.word). \(rating.advice)").font(.caption).padding(.horizontal, 8)
                ForEach(depth == 1 ? VedicAstrologyEngine.subPeriods(for: slot, childLevelName: "Pratyantar")
                        : VedicAstrologyEngine.monthlyPeriods(for: slot)) { PeriodRow(slot: $0, depth: depth + 1, engine: engine, parents: parents + [slot.lord]) }
                    .padding(.leading, 12)
            }
        }
    }
}

private func lightColor(_ level: Level) -> Color {
    level == .good ? .green : (level == .mixed ? .yellow : sindoor)
}
