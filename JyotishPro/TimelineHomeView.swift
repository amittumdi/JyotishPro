import SwiftUI

/// Life periods as one vertical line, with the running period opened up.
struct TimelineTabView: View {
    let chart: ComputedChart
    let priorityArea: String
    @State private var open: Int?
    @State private var sheet: Sheet?

    private enum Sheet: String, Identifiable { case year, levels; var id: String { rawValue } }

    var body: some View {
        let now = Date()
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Your timeline").font(.system(.largeTitle, design: .serif).bold())
                Text("Tap a major period to see its sub-periods.").font(.subheadline).opacity(0.7).padding(.bottom, 16)
                ForEach(Array(chart.mahadashas.enumerated()), id: \.offset) { i, maha in
                    let current = maha.startDate <= now && now < maha.endDate
                    let expanded = open == i || (open == nil && current)
                    HStack(alignment: .top, spacing: 14) {
                        VStack(spacing: 0) {
                            Circle().fill(current ? marigold : ivory.opacity(0.4)).frame(width: 14, height: 14)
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
                                ForEach(VedicAstrologyEngine.subPeriods(for: maha, childLevelName: "Antardasha")) { a in
                                    let live = a.startDate <= now && now < a.endDate
                                    HStack { Text(a.lord.rawValue).bold(); Spacer(); Text(range(a)) }
                                        .font(.caption)
                                        .padding(8)
                                        .background(live ? marigold.opacity(0.25) : panel, in: RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }
                        .padding(.bottom, 20)
                    }
                }
                HStack {
                    Button("Year forecast") { sheet = .year }
                    Spacer()
                    Button("All dasha levels") { sheet = .levels }
                }.tint(marigold)
            }
            .padding()
        }
        .foregroundColor(ivory)
        .background(ink.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .sheet(item: $sheet) { s in
            VStack(spacing: 0) {
                Button("Done") { sheet = nil }.padding()
                if s == .year { ForecastTabView(chart: chart, priorityArea: priorityArea) }
                else { DashasTabView(chart: chart) }
            }
        }
    }

    private func range(_ s: DashaSlot) -> String {
        let f = Date.FormatStyle.dateTime.month(.abbreviated).year()
        return "\(s.startDate.formatted(f)) to \(s.endDate.formatted(f))"
    }
}
