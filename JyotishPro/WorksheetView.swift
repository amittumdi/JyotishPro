import SwiftUI

struct WorksheetView: View {
    let chart: ComputedChart
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Planets (sidereal)") {
                    ScrollView(.horizontal) {
                        Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 8) {
                            GridRow { ForEach(["Graha", "Sign", "Degree", "House", "Nakshatra", "D9", "D10"], id: \.self) { Text($0).bold() } }
                            ForEach(chart.planets) { p in
                                GridRow {
                                    Text(p.graha.rawValue + (p.isRetrograde ? " (R)" : ""))
                                    Text(p.rashi.name)
                                    Text(dms(p.degreeInSign))
                                    Text("\(p.house)")
                                    Text("\(p.nakshatra) \(p.pada)")
                                    Text(VedicAstrologyEngine.navamshaRashi(for: p.siderealLongitude).name)
                                    Text(VedicAstrologyEngine.dashamshaRashi(for: p.siderealLongitude).name)
                                }
                            }
                        }.font(.caption)
                    }
                    Text("Lagna \(chart.lagna.name) \(dms(chart.lagnaDegree)), ayanamsa \(dms(chart.ayanamsa))").font(.caption)
                }
                ShadbalaSection(chart: chart)
                Section("Vimshottari dasha") {
                    ForEach(chart.mahadashas) { maha in
                        DisclosureGroup("\(maha.lord.rawValue): \(range(maha))") {
                            ForEach(VedicAstrologyEngine.subPeriods(for: maha, childLevelName: "Antardasha")) { a in
                                Text("\(a.lord.rawValue): \(range(a))").font(.caption)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Worksheet")
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private func dms(_ d: Double) -> String { String(format: "%d°%02d′", Int(d), Int((d - floor(d)) * 60)) }
    private func range(_ s: DashaSlot) -> String {
        "\(s.startDate.formatted(date: .abbreviated, time: .omitted)) to \(s.endDate.formatted(date: .abbreviated, time: .omitted))"
    }
}
