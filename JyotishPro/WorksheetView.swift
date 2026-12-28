import SwiftUI

struct WorksheetView: View {
    let chart: ComputedChart
    @State private var tab = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Picker("Section", selection: $tab) {
                        Text("Planets").tag(0)
                        Text("Strength").tag(1)
                        Text("Dashas").tag(2)
                        Text("Yogas").tag(3)
                    }.pickerStyle(.segmented)
                    if tab == 0 { planets } else if tab == 1 { strength } else if tab == 2 { dashas } else { yogaList }
                }.padding()
            }
            .nightScreen()
            .navigationTitle("Worksheet")
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    @ViewBuilder private var planets: some View {
        Text("Lagna \(chart.lagna.name) \(dms(chart.lagnaDegree)), \(chart.profile.ayanamsaSystem.rawValue) ayanamsa \(dms(chart.ayanamsa))").font(.caption)
        ForEach(chart.planets) { p in
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(p.graha.rawValue + (p.isRetrograde ? " (R)" : "")).font(.headline).foregroundColor(marigold)
                    Spacer()
                    Text("\(p.rashi.name) \(dms(p.degreeInSign))").font(.headline)
                }
                Text("House \(p.house)  ·  \(p.nakshatra), pada \(p.pada)")
                Text("D9 \(VedicAstrologyEngine.navamshaRashi(for: p.siderealLongitude).name)  ·  D10 \(VedicAstrologyEngine.dashamshaRashi(for: p.siderealLongitude).name)  ·  \(p.dignityLabel)")
                    .opacity(0.7)
            }.font(.subheadline).nightCard()
        }
    }

    @ViewBuilder private var strength: some View {
        let rows = Shadbala.rows(for: chart)
        let top = rows.map(\.total).max() ?? 1
        Text("Partial Shadbala in virupas. Several components are missing, so do not compare with required rupas.").font(.caption)
        ForEach(rows) { r in
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(r.graha.rawValue).font(.headline)
                    Spacer()
                    Text(String(format: "%.1f", r.total)).font(.headline)
                }
                ProgressView(value: r.total, total: top)
                Text(String(format: "Uccha %.1f · Positional %.1f · Dig %.1f · Paksha %.1f · Natural %.1f · Time %.1f",
                            r.uccha, r.positional, r.dig, r.paksha, r.natural, r.time)).font(.caption).opacity(0.7)
            }.nightCard()
        }
    }

    private var yogaList: some View {
        ForEach(Yogas.find(in: chart)) { y in
            VStack(alignment: .leading, spacing: 4) {
                Text(y.name).font(.headline).foregroundColor(marigold)
                Text(y.grahas.map(\.rawValue).joined(separator: ", ")).font(.caption)
                Text(y.meaning).font(.subheadline)
                Text(y.timing(in: chart).text).font(.caption)
            }.nightCard()
        }
    }

    private var dashas: some View {
        ForEach(chart.mahadashas) { maha in
            DisclosureGroup("\(maha.lord.rawValue): \(range(maha))") {
                ForEach(VedicAstrologyEngine.subPeriods(for: maha, childLevelName: "Antardasha")) { a in
                    HStack { Text(a.lord.rawValue); Spacer(); Text(range(a)) }.font(.caption).padding(.top, 4)
                }
            }.nightCard()
        }
    }

    private func dms(_ d: Double) -> String {
        let s = Int(d * 3600)
        return String(format: "%d°%02d′%02d″", s / 3600, s / 60 % 60, s % 60)
    }
    private func range(_ s: DashaSlot) -> String {
        let f = Date.FormatStyle.dateTime.month(.abbreviated).year()
        return "\(s.startDate.formatted(f)) to \(s.endDate.formatted(f))"
    }
}
