import SwiftUI

/// Life periods as one vertical line, with the running period opened up.
struct TimelineTabView: View {
    let chart: ComputedChart
    @State private var open: Int?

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
                                ForEach(VedicAstrologyEngine.subPeriods(for: maha, childLevelName: "Antardasha")) { PeriodRow(slot: $0, depth: 1) }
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
    @State private var open = false

    var body: some View {
        let live = slot.startDate <= Date() && Date() < slot.endDate
        let f = Date.FormatStyle.dateTime.day().month(.abbreviated).year()
        VStack(alignment: .leading, spacing: 6) {
            Button { open.toggle() } label: {
                HStack {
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
                ForEach(depth == 1 ? VedicAstrologyEngine.subPeriods(for: slot, childLevelName: "Pratyantar")
                        : VedicAstrologyEngine.monthlyPeriods(for: slot)) { PeriodRow(slot: $0, depth: depth + 1) }
                    .padding(.leading, 12)
            }
        }
    }
}
